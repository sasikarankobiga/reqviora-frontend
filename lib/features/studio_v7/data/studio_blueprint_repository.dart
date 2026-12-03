import '../../../core/network/api_client.dart';

typedef StudioBlueprintPreview =
    ({int draftVersion, Map<String, dynamic> blueprint, List<String> issues});

typedef StudioRequirementLink =
    ({String screenId, String feature, String requirementId});

class StudioBlueprintRepository {
  const StudioBlueprintRepository(this.api);

  final ApiClient api;

  Future<void> mapToBlueprint(
    String projectId,
    String token,
    List<StudioRequirementLink> links,
  ) async {
    final id = Uri.encodeComponent(projectId);
    final result = await api.post('/api/projects/$id/blueprints/map-studio', {
      'expectedConcurrencyToken': token,
      'links': [
        for (final link in links)
          {
            'screenId': link.screenId,
            'feature': link.feature,
            'requirementIds': [link.requirementId],
          },
      ],
    });
    if (result is! Map ||
        result['version'] is! int ||
        result['concurrencyToken'] is! String ||
        result['draft'] is! Map) {
      throw const FormatException('Invalid Studio mapping response.');
    }
  }

  Future<StudioBlueprintPreview> projectDraft(String projectId) async {
    final id = Uri.encodeComponent(projectId);
    final result = await api.get('/api/projects/$id/blueprints/studio-preview');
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
