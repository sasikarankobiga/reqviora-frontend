import 'dart:convert';

import '../../../core/auth/auth_session.dart';
import '../../../core/business_reference.dart';
import '../../../core/network/api_client.dart';
import '../domain/studio_models.dart';
import '../domain/studio_stitch_validation.dart';
import '../../privacy/data/external_ai_policy_repository.dart';

part 'studio_ai_response_helpers.dart';

bool _validDesignReference(String value) =>
    value.trim().isNotEmpty &&
    value.length <= 2048 &&
    !RegExp(r'[\x00-\x1f\x7f]').hasMatch(value);

class StudioDesignRef {
  const StudioDesignRef(this.ref, this.name);
  final String ref;
  final String name;

  factory StudioDesignRef.fromJson(dynamic value) {
    if (value is! Map ||
        value['designRef'] is! String ||
        !_validDesignReference(value['designRef'] as String) ||
        value['name'] is! String ||
        (value['name'] as String).trim().isEmpty ||
        (value['name'] as String).length > 120 ||
        RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(value['name'] as String)) {
      throw const FormatException('Invalid Stitch design reference.');
    }
    return StudioDesignRef(
      value['designRef'] as String,
      value['name'] as String,
    );
  }
}

class StudioBuilderJob {
  const StudioBuilderJob(this.id, this.state, {this.result, this.referenceId});
  final String id;
  final String state;
  final String? result;
  final String? referenceId;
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
    if (context.trim().isEmpty ||
        context.length > 20000 ||
        key.isEmpty ||
        key.length > 113) {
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
    final raw =
        cancel ? await api.post('$path/cancel', {}) : await api.get(path);
    ensureSession();
    return _job(raw, id);
  }

  Future<StudioBuilderJob?> recoverBuilderReceipt(String key) async {
    ensureSession();
    if (!_guid.hasMatch(key)) {
      throw ArgumentError('Invalid builder request ID.');
    }
    final path = Uri(
      path: '/api/ai/jobs/builder-assist/receipt',
      queryParameters: {'projectId': projectId},
    );
    try {
      final raw = await api.get(path.toString(), idempotencyKey: key);
      ensureSession();
      return _job(raw, null);
    } on ApiException catch (error) {
      if (error.statusCode != 404) rethrow;
      ensureSession();
      return null;
    }
  }

  StudioBuilderJob _job(dynamic raw, String? expectedId) {
    if (raw is! Map ||
        raw['id'] is! String ||
        !_guid.hasMatch(raw['id'] as String) ||
        (expectedId != null &&
            (raw['id'] != expectedId || raw['projectId'] != projectId)) ||
        ![
          'pending',
          'queued',
          'running',
          'completed',
          'failed',
          'cancelled',
        ].contains(raw['state'])) {
      throw const FormatException('Invalid builder job response.');
    }
    final result = raw['result'];
    if (expectedId != null &&
        raw['state'] == 'completed' &&
        result is! String) {
      throw const FormatException('Completed builder job has no result.');
    }
    return StudioBuilderJob(
      raw['id'] as String,
      raw['state'] as String,
      result: result is String ? result : null,
      referenceId: readBusinessReference(raw['referenceId'], 'AIJ'),
    );
  }

  Future<List<String>> confirmedRequirements() async {
    final candidates = await confirmedCandidates();
    return candidates
        .map((item) => '${item.title}: ${item.description}')
        .toList();
  }

  Future<List<({String id, String title, String description})>>
  confirmedCandidates() async {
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
        if ((status == 1 ||
                (status is String && status.toLowerCase() == 'confirmed')) &&
            item['confirmedBy'] != null &&
            item['confirmedAt'] != null) {
          if (item['id'] is! String ||
              item['title'] is! String ||
              item['description'] is! String) {
            throw const FormatException('Invalid confirmed requirement.');
          }
          result.add((
            id: item['id'] as String,
            title: item['title'] as String,
            description: item['description'] as String,
          ));
        }
      }
      if (raw.length < 100) break;
      if (offset == 400) {
        throw const FormatException(
          'Too many requirements for one AI request.',
        );
      }
    }
    return result;
  }

  Future<List<StudioDesignRef>> generate(
    String prompt,
    String device, {
    String? designRef,
  }) async {
    ensureSession();
    if (prompt.trim().isEmpty ||
        prompt.length > 8000 ||
        !['MOBILE', 'DESKTOP', 'TABLET', 'AGNOSTIC'].contains(device) ||
        (designRef != null && !_validDesignReference(designRef))) {
      throw ArgumentError('Invalid Stitch prompt or device.');
    }
    final raw = await api.postProvider(
      '$_designs/${designRef == null ? 'generate' : 'regenerate'}',
      {
        if (designRef != null) 'designRef': designRef,
        'prompt': prompt,
        'deviceType': device,
        'consentGranted': true,
      },
    );
    ensureSession();
    if (raw is! List || raw.isEmpty || raw.length > 20) {
      throw const FormatException('Invalid Stitch generation response.');
    }
    final designs = raw.map(StudioDesignRef.fromJson).toList();
    if (designs.map((design) => design.ref).toSet().length != designs.length) {
      throw const FormatException('Duplicate Stitch design reference.');
    }
    return designs;
  }

  Future<StudioDesignRef> retrieve(String designRef) async {
    ensureSession();
    if (!_validDesignReference(designRef)) {
      throw ArgumentError('Invalid Stitch design reference.');
    }
    final raw = await api.postProvider('$_designs/retrieve', {
      'designRef': designRef,
    });
    ensureSession();
    final result = StudioDesignRef.fromJson(raw);
    if (result.ref != designRef) {
      throw const FormatException('Design reference changed.');
    }
    return result;
  }

  Future<StudioScreen> preview(String designRef) async {
    ensureSession();
    if (!_validDesignReference(designRef)) {
      throw ArgumentError('Invalid Stitch design reference.');
    }

    final raw = await api.postProvider('$_designs/import-preview', {
      'designRef': designRef,
    });

    ensureSession();

    if (raw is! Map || raw['id'] is! String) {
      throw const FormatException('Invalid editable design.');
    }

    return validateImportedStitchScreen(raw, raw['id'] as String);
  }
}
