import 'dart:convert';

import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../domain/studio_models.dart';
import '../../privacy/data/external_ai_policy_repository.dart';

class StudioDesignRef {
  const StudioDesignRef(this.ref, this.name);
  final String ref;
  final String name;

  factory StudioDesignRef.fromJson(dynamic value) {
    if (value is! Map ||
        value['designRef'] is! String ||
        (value['designRef'] as String).trim().isEmpty ||
        (value['designRef'] as String).length > 2048 ||
        value['name'] is! String ||
        (value['name'] as String).trim().isEmpty) {
      throw const FormatException('Invalid Stitch design reference.');
    }
    return StudioDesignRef(value['designRef'] as String, value['name'] as String);
  }
}

class StudioBuilderJob {
  const StudioBuilderJob(this.id, this.state, {this.result});
  final String id;
  final String state;
  final String? result;
  bool get terminal => ['completed', 'failed', 'cancelled'].contains(state);
}

/// Project-scoped AI contracts. Provider secrets stay on the backend.
class StudioAiRepository {
  StudioAiRepository(this.api, this.projectId)
    : _generation = authSession.generation {
    if (!_guid.hasMatch(projectId)) {
      throw ArgumentError('A server project ID is required.');
    }
  }
  final ApiClient api;
  final String projectId;
  final int _generation;
  static final _guid = RegExp(
    r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );
  String get _designs => '/api/projects/$projectId/stitch/designs';

  void ensureSession() {
    if (!authSession.authenticated || authSession.generation != _generation) {
      throw const ApiException(401, 'The account session changed.');
    }
  }

  Future<StudioBuilderJob> submitBuilder(String context, String key) async {
    ensureSession();
    if (context.trim().isEmpty || context.length > 20000 ||
        key.isEmpty || key.length > 113) {
      throw ArgumentError('Invalid builder context or request key.');
    }
    final raw = await api.post('/api/ai/jobs/builder-assist', {
      'projectId': projectId,
      'context': context,
      'consentGranted': true,
    }, key: key);
    ensureSession();
    return _job(raw, null);
  }

  Future<StudioBuilderJob> job(String id, {bool cancel = false}) async {
    ensureSession();
    if (!_guid.hasMatch(id)) throw ArgumentError('Invalid AI job ID.');
    final path = '/api/ai/jobs/$id';
    final raw = cancel ? await api.post('$path/cancel', {}) : await api.get(path);
    ensureSession();
    return _job(raw, id);
  }

  StudioBuilderJob _job(dynamic raw, String? expectedId) {
    if (raw is! Map ||
        raw['id'] is! String ||
        !_guid.hasMatch(raw['id'] as String) ||
        (expectedId != null &&
            (raw['id'] != expectedId || raw['projectId'] != projectId)) ||
        !['pending', 'queued', 'running', 'completed', 'failed', 'cancelled']
            .contains(raw['state'])) {
      throw const FormatException('Invalid builder job response.');
    }
    final result = raw['result'];
    if (expectedId != null && raw['state'] == 'completed' && result is! String) {
      throw const FormatException('Completed builder job has no result.');
    }
    return StudioBuilderJob(
      raw['id'] as String, raw['state'] as String,
      result: result is String ? result : null,
    );
  }

  Future<List<String>> confirmedRequirements() async {
    final candidates = await confirmedCandidates();
    return candidates.map((item) => '${item.title}: ${item.description}').toList();
  }

  Future<List<({String id, String title, String description})>> confirmedCandidates() async {
    ensureSession();
    final result = <({String id, String title, String description})>[];
    for (var offset = 0; offset < 500; offset += 100) {
      final raw = await api.get(
        '/api/projects/$projectId/requirements/candidates?offset=$offset&limit=100',
      );
      ensureSession();
      if (raw is! List) throw const FormatException('Invalid candidate list.');
      for (final item in raw) {
        if (item is! Map) throw const FormatException('Invalid candidate.');
        final status = item['status'];
        if ((status == 1 || (status is String && status.toLowerCase() == 'confirmed')) &&
            item['confirmedBy'] != null && item['confirmedAt'] != null) {
          if (item['id'] is! String || item['title'] is! String || item['description'] is! String) {
            throw const FormatException('Invalid confirmed requirement.');
          }
          result.add((id: item['id'] as String, title: item['title'] as String,
            description: item['description'] as String));
        }
      }
      if (raw.length < 100) break;
      if (offset == 400) {
        throw const FormatException('Too many requirements for one AI request.');
      }
    }
    return result;
  }

  Future<List<StudioDesignRef>> generate(
    String prompt, String device, {String? designRef}
  ) async {
    ensureSession();
    if (prompt.trim().isEmpty || prompt.length > 8000 ||
        !['MOBILE', 'DESKTOP', 'TABLET', 'AGNOSTIC'].contains(device)) {
      throw ArgumentError('Invalid Stitch prompt or device.');
    }
    final raw = await api.postProvider(
      '$_designs/${designRef == null ? 'generate' : 'regenerate'}',
      {
        if (designRef != null) 'designRef': designRef,
        'prompt': prompt, 'deviceType': device, 'consentGranted': true,
      },
    );
    ensureSession();
    if (raw is! List || raw.isEmpty || raw.length > 20) {
      throw const FormatException('Invalid Stitch generation response.');
    }
    return raw.map(StudioDesignRef.fromJson).toList();
  }

  Future<StudioDesignRef> retrieve(String designRef) async {
    ensureSession();
    final raw = await api.postProvider('$_designs/retrieve', {'designRef': designRef});
    ensureSession();
    final result = StudioDesignRef.fromJson(raw);
    if (result.ref != designRef) throw const FormatException('Design reference changed.');
    return result;
  }

  Future<StudioScreen> preview(String designRef) async {
    ensureSession();
    final raw = await api.postProvider('$_designs/import-preview', {'designRef': designRef});
    ensureSession();
    if (raw is! Map || raw['id'] is! String ||
        !RegExp(r'^stitch-[a-f0-9]{24}$').hasMatch(raw['id'] as String) ||
        raw['name'] is! String || raw['generated'] != true ||
        raw['elements'] is! List || raw['properties'] is! Map ||
        raw['features'] is! List) {
      throw const FormatException('Invalid editable design.');
    }
    final elements = raw['elements'] as List;
    final properties = raw['properties'] as Map;
    if (elements.isEmpty || elements.length > 80 ||
        elements.any((e) => e is! String) ||
        elements.toSet().length != elements.length ||
        elements.any((e) => properties[e] is! Map ||
            properties[e]['kind'] is! String || properties[e]['label'] is! String ||
            ![...componentKinds, 'Header'].contains(properties[e]['kind']))) {
      throw const FormatException('Unsupported editable design components.');
    }
    return StudioScreen.fromJson(Map<String, dynamic>.from(raw));
  }
}

List<Map<String, String>> parseStudioBuilderSuggestions(String json) {
  final value = jsonDecode(json);
  if (value is! Map || value['schemaVersion'] != '1.0' ||
      value.length != 7 ||
      !['schemaVersion', 'audiences', 'roles', 'features', 'screens',
        'navigation', 'nextSteps'].every(value.containsKey)) {
    throw const FormatException('Unsupported AI suggestion schema.');
  }
  final suggestions = <Map<String, String>>[];
  void add(String kind, String title) {
    suggestions.add({'kind': kind, 'title': title, 'status': 'pending'});
  }
  bool valid(dynamic item) => item is String && item.trim().isNotEmpty &&
      item.length <= 200 && !RegExp(r'[\x00-\x1f\x7f]').hasMatch(item);
  const fields = {
    'audiences': 'audience', 'roles': 'role', 'features': 'feature',
    'screens': 'screen', 'nextSteps': 'next step',
  };
  for (final field in fields.entries) {
    final list = value[field.key];
    if (list is! List || list.length > 30 ||
        list.any((item) => !valid(item)) || list.toSet().length != list.length) {
      throw const FormatException('Invalid AI suggestions.');
    }
    for (final item in list) {
      add(field.value, item as String);
    }
  }
  final routes = value['navigation'];
  final screens = value['screens'] as List;
  if (routes is! List || routes.length > 30) {
    throw const FormatException('Invalid navigation suggestions.');
  }
  for (final route in routes) {
    if (route is! Map || route.length != 3 || !screens.contains(route['from']) ||
        !screens.contains(route['to']) || !valid(route['trigger'])) {
      throw const FormatException('Invalid navigation suggestion.');
    }
    add('navigation', "${route['from']} → ${route['to']} (${route['trigger']})");
  }
  return suggestions;
}

String studioAiError(Object error) {
  if (isExternalAiConsentError(error)) return externalAiConsentMessage;
  if (error is ApiException) {
    if (error.message.startsWith('STITCH_ASSET_UNAVAILABLE (HTTP ')) {
      return 'Stitch design assets are unavailable. Keep the saved design reference and retry its preview when the provider is ready. No editable screen was imported.';
    }
    if (error.message.startsWith('STITCH_TOOL_FAILED (HTTP ')) {
      return 'Stitch could not complete the provider operation. Check the saved design reference before retrying; no new result was applied.';
    }
    return switch (error.statusCode) {
      0 || 504 => 'Request timed out or disconnected. Check status before retrying.',
      401 => 'Your session expired. Sign in again.',
      403 => 'Check your project edit permission.',
      404 => 'This operation or design is not available on the connected backend.',
      409 => 'Draft conflict. Reopen and compare the latest saved draft.',
      429 => 'Provider quota or rate limit reached. Try again later.',
      503 => 'The provider is not configured or is unavailable.',
      _ => 'AI request failed (HTTP ${error.statusCode}). No result was applied.',
    };
  }
  return 'Invalid or unavailable AI response. No result was applied.';
}
