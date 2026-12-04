import 'package:flutter/foundation.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_storage.dart';
import '../../../core/frontend_identity/frontend_identity.dart';
import '../../projects/data/demo_projects_repository.dart';
import 'dart:convert';
import 'studio_models.dart';
import 'studio_stitch_validation.dart';
import 'studio_review_sources.dart';
import '../data/studio_blueprint_repository.dart';
export 'studio_models.dart';

part 'studio_state_persistence.dart';
part 'studio_state_import.dart';

class StudioController extends ChangeNotifier {
  StudioController(this.projectId);

  final int _sessionGeneration = authSession.generation;
  final String _storageScope = frontendIdentity.storageScope;

  bool get _sessionCurrent =>
      authSession.generation == _sessionGeneration &&
      (!isLocalDemo || frontendIdentity.storageScope == _storageScope);
  final String projectId;
  StudioDraft draft = StudioDraft();
  bool loading = false;
  bool loaded = false;
  bool saving = false;
  bool serverSaved = false;
  bool _serverDraftReady = false;
  bool get canUseServerAi =>
      !isLocalDemo &&
      _sessionCurrent &&
      authSession.authenticated &&
      _serverDraftReady &&
      !draft.approved;
  String? error;
  String? token;
  Map<String, dynamic> rawDraft = {};
  int localRevision = 0;
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  bool get canUndo => _undoStack.isNotEmpty && !draft.approved;
  bool get canRedo => _redoStack.isNotEmpty && !draft.approved;

  void _persistLocal() {
    if (!isLocalDemo || !_sessionCurrent) return;
    try {
      demoWrite(
        'studio:${frontendIdentity.storageScope}:$projectId',
        jsonEncode(draft.toJson()),
      );
      serverSaved = true;
      error = null;
    } catch (_) {
      serverSaved = false;
      error = 'Browser storage is unavailable. Export a draft ZIP for backup.';
    }
  }

  void undo() {
    if (!_sessionCurrent || !canUndo) return;
    _redoStack.add(jsonEncode(draft.toJson()));
    draft = StudioDraft.fromJson(
      Map<String, dynamic>.from(jsonDecode(_undoStack.removeLast()) as Map),
    );
    localRevision++;
    serverSaved = false;
    _persistLocal();
    notifyListeners();
  }

  void redo() {
    if (!_sessionCurrent || !canRedo) return;
    _undoStack.add(jsonEncode(draft.toJson()));
    draft = StudioDraft.fromJson(
      Map<String, dynamic>.from(jsonDecode(_redoStack.removeLast()) as Map),
    );
    localRevision++;
    serverSaved = false;
    _persistLocal();
    notifyListeners();
  }

  bool restoreSnapshot(int index) {
    if (!_sessionCurrent ||
        draft.approved ||
        index < 0 ||
        index >= draft.revisions.length) {
      return false;
    }
    final raw = draft.revisions[index]['data'];
    if (raw is! String) return false;
    try {
      final parsed = StudioDraft.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
      final history = List<Map<String, dynamic>>.from(draft.revisions);
      change(() {
        draft = parsed;
        draft.revisions.addAll(history);
        if (draft.revisions.length > 20) {
          draft.revisions.removeRange(0, draft.revisions.length - 20);
        }
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  void change(VoidCallback operation) {
    if (!_sessionCurrent || draft.approved) return;
    final before = jsonEncode(draft.toJson());
    operation();
    final after = jsonEncode(draft.toJson());
    if (after == before) return;
    _undoStack.add(before);
    if (_undoStack.length > 30) _undoStack.removeAt(0);
    _redoStack.clear();
    localRevision++;
    serverSaved = false;
    _persistLocal();
    notifyListeners();
  }

  void seed({
    required String name,
    required String category,
    required String target,
    required String webStack,
  }) {
    change(() {
      draft.name = name;
      draft.category = category;
      draft.target = target;
      draft.targets
        ..clear()
        ..add(target);
      draft.webStack = webStack;
    });
  }

  void ensureSuggestedScreens() {
    if (draft.screenSuggestionsShown) return;
    change(() => draft.screenSuggestionsShown = true);
  }

  String newId() =>
      'sc-${DateTime.now().microsecondsSinceEpoch}-${draft.screens.length}';

  void _notifyStudioState() => notifyListeners();

  Future<void> load(ApiClient api) => _loadDraft(api);

  Future<bool> save(
    ApiClient api, {
    bool publishReviewSources = false,
    int? advanceToStep,
  }) => _saveDraft(
    api,
    publishReviewSources: publishReviewSources,
    advanceToStep: advanceToStep,
  );

  Future<bool> importStitchDesign(
    ApiClient api,
    String designRef,
    String previewScreenId,
  ) => _importStitchDesign(api, designRef, previewScreenId);

  /// Map explicit, reviewed requirement links to the canonical server draft.
  Future<bool> mapCanonicalBlueprint(
    ApiClient api,
    List<Map<String, dynamic>> links,
    int reviewedRevision,
  ) async {
    if (!canUseServerAi || saving || localRevision != reviewedRevision) {
      return false;
    }
    if (!serverSaved && !await save(api)) return false;
    if (!canUseServerAi ||
        saving ||
        token == null ||
        localRevision != reviewedRevision) {
      return false;
    }
    saving = true;
    error = null;
    notifyListeners();
    try {
      final response = await StudioBlueprintRepository(
        api,
      ).mapStudio(projectId, token!, links);
      if (!_sessionCurrent) return false;
      final envelope = Map<String, dynamic>.from(response['draft'] as Map);
      if (envelope['studioV7'] is! Map) {
        throw const FormatException('Studio draft missing from receipt.');
      }
      token = _readToken(response);
      rawDraft = envelope;
      serverSaved = localRevision == reviewedRevision;
      if (!serverSaved) {
        error =
            'Blueprint mapped from the saved draft, but local changes need review before mapping again.';
      }
      return serverSaved;
    } catch (e) {
      serverSaved = false;
      error =
          e is ApiException && e.statusCode == 409
              ? 'Draft or confirmed requirements changed. Reopen the project and review mappings.'
              : 'Blueprint mapping was not confirmed. Check backend support and the current draft before retrying.';
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  String _readToken(Map response) {
    final value = response['concurrencyToken'];
    if (value is! String || value.trim().isEmpty) {
      throw const FormatException('Missing draft concurrency token.');
    }
    return value;
  }

  /// Local snapshot only. This is NOT server-side project approval.
  void snapshot() {
    if (!_sessionCurrent || draft.approved) return;
    final json = jsonEncode({...draft.toJson(), 'revisions': []});
    change(() {
      draft.revision += 1;
      draft.revisions.add({
        'label': 'Draft snapshot ${draft.revision}',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'data': json,
      });
      if (draft.revisions.length > 20) draft.revisions.removeAt(0);
    });
  }
}

final Map<String, StudioController> _controllers = {};

int _controllerGeneration = authSession.generation;

void _clearPreviousSessionControllers() {
  if (_controllerGeneration == authSession.generation) return;
  _controllers.clear();
  _controllerGeneration = authSession.generation;
}

StudioController studioFor(String projectId) {
  _clearPreviousSessionControllers();
  return _controllers.putIfAbsent(
    '${authSession.generation}/$projectId',
    () => StudioController(projectId),
  );
}
