import 'package:flutter/foundation.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_storage.dart';
import '../../../core/frontend_identity/frontend_identity.dart';
import '../../projects/data/demo_projects_repository.dart';
import 'dart:convert';
import 'studio_models.dart';
import 'studio_review_sources.dart';
import '../data/studio_blueprint_repository.dart';
export 'studio_models.dart';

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
  bool get canUseServerAi => !isLocalDemo && _sessionCurrent &&
      authSession.authenticated && _serverDraftReady && !draft.approved;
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

  Future<void> load(ApiClient api) async {
    if (!_sessionCurrent || loaded || loading) return;
    loading = true;
    notifyListeners();
    if (isLocalDemo) {
      try {
        final record = DemoProjectsRepository().lookup(projectId);
        if (record != null) {
          draft.name = '${record['name'] ?? draft.name}';
          draft.category = '${record['industry'] ?? draft.category}';
          final target =
              '${record['primaryPlatform'] ?? 'mobile'}'.toLowerCase();
          draft.target =
              target == 'web'
                  ? 'Web'
                  : target == 'desktop'
                  ? 'Desktop'
                  : 'Mobile';
          draft.targets
            ..clear()
            ..add(draft.target);
          draft.idea = '${record['description'] ?? ''}';
        }
        final saved = demoRead(
          'studio:${frontendIdentity.storageScope}:$projectId',
        );
        if (saved != null) {
          draft = StudioDraft.fromJson(
            Map<String, dynamic>.from(jsonDecode(saved) as Map),
          );
        }
        serverSaved = true;
      } catch (_) {
        error = 'This project could not be loaded from local browser storage.';
      } finally {
        loaded = true;
        loading = false;
        notifyListeners();
      }
      return;
    }
    try {
      try {
        final response = await api.get(
          '/api/projects/$projectId/drafts/current',
        );
        if (!_sessionCurrent) return;
        if (response is! Map || response['draft'] is! Map) {
          throw const FormatException('Invalid current draft response.');
        }
        token = _readToken(response);
        rawDraft = Map<String, dynamic>.from(response['draft'] as Map);
        if (rawDraft['studioV7'] is Map) {
          draft = StudioDraft.fromJson(
            Map<String, dynamic>.from(rawDraft['studioV7'] as Map),
          );
        }
        if (response['approvedRevisionId'] != null) draft.approved = true;
      } on ApiException catch (e) {
        if (e.statusCode != 404) rethrow;
      }
      if (!_sessionCurrent) return;
      final project = await api.get('/api/projects/$projectId');
      if (!_sessionCurrent) return;
      if (project is! Map || project['id'] != projectId) {
        throw const FormatException('Invalid project response.');
      }
      if (draft.name == 'Untitled project') {
        draft.name = '${project['name'] ?? draft.name}';
        draft.category = '${project['industry'] ?? draft.category}';
        final t = '${project['primaryPlatform'] ?? 'mobile'}'.toLowerCase();
        draft.target =
            t == 'web'
                ? 'Web'
                : t == 'desktop'
                ? 'Desktop'
                : 'Mobile';
        draft.targets
          ..clear()
          ..add(draft.target);
      }
      serverSaved = rawDraft['studioV7'] is Map;
      _serverDraftReady = true;
    } catch (_) {
      error =
          'Backend unavailable: continue editing locally. Draft is not saved to the server.';
    } finally {
      loaded = true;
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> save(
    ApiClient api, {
    bool publishReviewSources = false,
    int? advanceToStep,
  }) async {
    if (!_sessionCurrent || saving || draft.approved) return false;
    if (!isLocalDemo && !_serverDraftReady) {
      error =
          'The current server draft could not be loaded. Reopen the project before saving.';
      notifyListeners();
      return false;
    }
    final requestedStep =
        (advanceToStep ?? draft.highestStep).clamp(1, 8).toInt();
    final savedStep =
        requestedStep > draft.highestStep ? requestedStep : draft.highestStep;
    saving = true;
    error = null;
    notifyListeners();
    if (isLocalDemo) {
      try {
        draft.lastSavedAt = DateTime.now().toUtc().toIso8601String();
        demoWrite(
          'studio:${frontendIdentity.storageScope}:$projectId',
          jsonEncode({...draft.toJson(), 'highestStep': savedStep}),
        );
        draft.highestStep = savedStep;
        serverSaved = true;
        return true;
      } catch (_) {
        serverSaved = false;
        error =
            'Browser storage is blocked. Download the draft ZIP before closing.';
        return false;
      } finally {
        saving = false;
        notifyListeners();
      }
    }
    final before = localRevision;
    try {
      final data = {
        ...rawDraft,
        'studioV7': {...draft.toJson(), 'highestStep': savedStep},
      };
      if (publishReviewSources) appendStudioReviewSources(data, draft);
      final response = await api.put(
        '/api/projects/$projectId/drafts/current',
        {'draft': data, 'expectedConcurrencyToken': token},
      );
      if (!_sessionCurrent) return false;
      if (response is! Map) {
        throw const FormatException('Invalid save response.');
      }
      token = _readToken(response);
      rawDraft = data;
      serverSaved = before == localRevision;
      if (savedStep > draft.highestStep) {
        draft.highestStep = savedStep;
      }
      draft.lastSavedAt = DateTime.now().toUtc().toIso8601String();
      return serverSaved;
    } catch (e) {
      error =
          e is ApiException && e.statusCode == 409
              ? 'Draft conflict: reload and compare remote changes before saving.'
              : 'Draft was not saved to the backend. ${e is ApiException ? e.message : 'Check your connection.'}';
      serverSaved = false;
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  /// Save existing edits first, then perform the server's append-only import
  /// against the resulting concurrency token. Never replace local edits with
  /// a stale response, including edits made while the provider is processing.
  Future<bool> importStitchDesign(
    ApiClient api, String designRef, String previewScreenId,
  ) async {
    if (!canUseServerAi || saving) return false;
    if (!await save(api)) return false;
    if (!canUseServerAi || saving || token == null) return false;
    final before = localRevision;
    final expectedToken = token!;
    saving = true;
    error = null;
    notifyListeners();
    try {
      final response = await api.postProvider(
        '/api/projects/$projectId/stitch/designs/import',
        {'designRef': designRef, 'expectedConcurrencyToken': expectedToken},
      );
      if (!_sessionCurrent) return false;
      if (response is! Map || response['draft'] is! Map ||
          response['approvedRevisionId'] != null) {
        throw const FormatException('Invalid import receipt.');
      }
      final serverDraft = Map<String, dynamic>.from(response['draft'] as Map);
      if (serverDraft['studioV7'] is! Map) {
        throw const FormatException('Imported Studio draft missing.');
      }
      final remote = StudioDraft.fromJson(
        Map<String, dynamic>.from(serverDraft['studioV7'] as Map),
      );
      final screen = remote.screens.where((s) => s.id == previewScreenId).firstOrNull;
      if (screen == null || !screen.generated || screen.elements.isEmpty) {
        throw const FormatException('Imported screen is missing.');
      }
      final nextToken = _readToken(response);
      final editedWhileImporting = localRevision != before;
      if (!draft.screens.any((s) => s.id == screen.id)) {
        change(() => draft.screens.add(screen));
      }
      // Server returns the complete preserved envelope. Later saves merge the
      // live editor state into it using the new token.
      rawDraft = serverDraft;
      token = nextToken;
      serverSaved = !editedWhileImporting;
      return true;
    } catch (e) {
      serverSaved = false;
      error = e is ApiException && e.statusCode == 409
          ? 'Draft conflict. Reopen and compare remote changes before importing.'
          : 'Import was not confirmed. Check the saved draft before retrying.';
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  /// Map explicit, reviewed requirement links to the canonical server draft.
  Future<bool> mapCanonicalBlueprint(ApiClient api, List<Map<String, dynamic>> links,
      int reviewedRevision) async {
    if (!canUseServerAi || saving || localRevision != reviewedRevision) return false;
    if (!serverSaved && !await save(api)) return false;
    if (!canUseServerAi || saving || token == null || localRevision != reviewedRevision) return false;
    saving = true;
    error = null;
    notifyListeners();
    try {
      final response = await StudioBlueprintRepository(api).mapStudio(projectId, token!, links);
      if (!_sessionCurrent) return false;
      final envelope = Map<String, dynamic>.from(response['draft'] as Map);
      if (envelope['studioV7'] is! Map) throw const FormatException('Studio draft missing from receipt.');
      token = _readToken(response);
      rawDraft = envelope;
      serverSaved = localRevision == reviewedRevision;
      if (!serverSaved) {
        error = 'Blueprint mapped from the saved draft, but local changes need review before mapping again.';
      }
      return serverSaved;
    } catch (e) {
      serverSaved = false;
      error = e is ApiException && e.statusCode == 409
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
