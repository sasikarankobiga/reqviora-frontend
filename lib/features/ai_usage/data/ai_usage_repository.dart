import '../../../core/network/api_client.dart';
import '../domain/ai_usage_models.dart';

class AiUsageRepository {
  AiUsageRepository(this._api);
  final ApiClient _api;

  Future<(AiUsageWindow, AiQuota)> project(
    String projectId, {
    int days = 30,
  }) async {
    final id = _guid(projectId);
    _days(days);
    final values = await Future.wait([
      _api.get('/api/projects/$id/ai-usage?days=$days'),
      _api.get('/api/projects/$id/ai-usage/quota'),
    ]);
    return (
      AiUsageWindow.fromJson(_map(values[0])),
      AiQuota.fromJson(_map(values[1])),
    );
  }

  Future<AiUsageWindow> adminSummary({String? projectId, int days = 30}) async {
    _days(days);
    final query = projectId == null || projectId.isEmpty
        ? ''
        : '&projectId=${_guid(projectId)}';
    return AiUsageWindow.fromJson(
      _map(await _api.get('/api/admin/ai-usage/summary?days=$days$query')),
    );
  }

  Future<List<AiUsageAttempt>> adminAttempts({
    String? projectId,
    int days = 30,
    int offset = 0,
    int limit = 50,
  }) async {
    _days(days);
    if (offset < 0 || limit < 1 || limit > 100) {
      throw ArgumentError('Invalid page.');
    }
    final query = projectId == null || projectId.isEmpty
        ? ''
        : '&projectId=${_guid(projectId)}';
    final data = await _api.get(
      '/api/admin/ai-usage/attempts?days=$days&offset=$offset&limit=$limit$query',
    );
    if (data is! List) throw const FormatException('Invalid attempt response.');
    return data
        .map((x) => AiUsageAttempt.fromJson(_map(x)))
        .toList(growable: false);
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid AI usage response.');
    }
    return Map<String, dynamic>.from(value);
  }

  static void _days(int value) {
    if (value < 1 || value > 90) throw ArgumentError('Days must be 1 to 90.');
  }

  static String _guid(String value) {
    if (!RegExp(r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$')
        .hasMatch(value)) {
      throw ArgumentError('Invalid project.');
    }
    return value;
  }
}
