import '../../../core/network/api_client.dart';
import '../../../core/auth/auth_session.dart';
import 'studio_blueprint_mapping_validation.dart';

typedef StudioBlueprintPreview =
    ({int draftVersion, Map<String, dynamic> blueprint, List<String> issues});

class StudioBlueprintRepository {
  const StudioBlueprintRepository(this.api);

  final ApiClient api;

  Future<List<({String id, String title})>> confirmedCandidates(
    String projectId,
  ) async {
    final generation = authSession.generation;
    final result = <({String id, String title})>[];
    final seen = <String>{};
    for (var offset = 0; offset < 500; offset += 100) {
      final raw = await api.get(
        '/api/projects/${Uri.encodeComponent(projectId)}/requirements/candidates?offset=$offset&limit=100',
      );
      if (authSession.generation != generation) {
        throw StateError('Session changed.');
      }
      if (raw is! List) {
        throw const FormatException('Invalid requirements list.');
      }
      for (final item in raw) {
        if (item is! Map) throw const FormatException('Invalid requirement.');
        final status = item['status'];
        if ((status == 1 ||
                (status is String && status.toLowerCase() == 'confirmed')) &&
            item['confirmedBy'] != null &&
            item['confirmedAt'] != null) {
          final id = item['id'], title = item['title'];
          if (id is! String ||
              id.isEmpty ||
              id.length > 100 ||
              title is! String ||
              title.trim().isEmpty ||
              !seen.add(id)) {
            throw const FormatException('Invalid confirmed requirement.');
          }
          result.add((id: id, title: title));
        }
      }
      if (raw.length < 100) return result;
    }
    throw const FormatException(
      'Too many requirements. Review the source requirements first.',
    );
  }

  Future<Map<String, dynamic>> mapStudio(
    String projectId,
    String token,
    List<Map<String, dynamic>> links,
  ) async {
    validateStudioBlueprintLinks(links);
    if (token.trim().isEmpty) {
      throw ArgumentError(
        'A saved draft and explicit feature mappings are required.',
      );
    }
    final generation = authSession.generation;
    final raw = await api.post(
      '/api/projects/${Uri.encodeComponent(projectId)}/blueprints/map-studio',
      {'links': links, 'expectedConcurrencyToken': token},
    );
    if (authSession.generation != generation) {
      throw StateError('Session changed.');
    }
    if (raw is! Map ||
        raw['projectId'] != projectId ||
        raw['version'] is! int ||
        raw['draft'] is! Map ||
        raw['concurrencyToken'] is! String ||
        (raw['concurrencyToken'] as String).isEmpty ||
        raw['approvedRevisionId'] != null ||
        (raw['draft'] as Map)['studioBlueprintMapped'] != true) {
      throw const FormatException('Invalid Blueprint mapping receipt.');
    }
    return Map<String, dynamic>.from(raw);
  }

  Future<StudioBlueprintPreview> projectDraft(String projectId) async {
    final id = Uri.encodeComponent(projectId);
    final generation = authSession.generation;
    final result = await api.get('/api/projects/$id/blueprints/studio-preview');
    if (authSession.generation != generation) {
      throw StateError('Session changed.');
    }
    if (result is! Map ||
        result['draftVersion'] is! int ||
        result['projection'] is! Map) {
      throw const FormatException('Invalid Studio projection response.');
    }
    final projection = result['projection'] as Map;
    final blueprint = projection['blueprint'];
    final issues = projection['issues'];
    if (projection['mappingVersion'] != 'studio-blueprint-v1' ||
        blueprint is! Map<String, dynamic> ||
        blueprint['projectId'] != projectId ||
        issues is! List) {
      throw const FormatException('Unsupported Studio Blueprint projection.');
    }
    return (
      draftVersion: result['draftVersion'] as int,
      blueprint: blueprint,
      issues:
          issues.map((issue) {
            if (issue is! Map || issue['message'] is! String) {
              throw const FormatException('Invalid Studio projection issue.');
            }
            return '${issue['message']}';
          }).toList(),
    );
  }
}
