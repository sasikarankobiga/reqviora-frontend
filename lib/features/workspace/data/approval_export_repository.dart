import '../../../core/network/api_client.dart';
import '../../../core/auth/auth_session.dart';

class ApprovalExportRepository {
  const ApprovalExportRepository(this.api);

  final ApiClient api;

  void _checkSession(int generation) {
    if (authSession.generation != generation) {
      throw const ApiException(401, 'The account session changed.');
    }
  }

  String _project(String projectId) => '/api/projects/$projectId';

  Map<String, dynamic> _object(dynamic value) {
    if (value is! Map) {
      throw const FormatException('Invalid server response');
    }

    return Map<String, dynamic>.from(value);
  }

  List<Map<String, dynamic>> _list(dynamic value) {
    if (value is! List) {
      throw const FormatException('Invalid server list response');
    }

    return value.map(_object).toList();
  }

  void _requireGuid(String value, String field) {
    if (!RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(value) ||
        value == '00000000-0000-0000-0000-000000000000') {
      throw ArgumentError('Invalid $field');
    }
  }

  void _requireMatchingId(dynamic actual, String expected, String field) {
    if (actual is! String || actual.toLowerCase() != expected.toLowerCase()) {
      throw FormatException('Unexpected $field in server response.');
    }
  }

  void _validateResponseId(dynamic value, String field) {
    if (value is! String) {
      throw FormatException('Missing $field in server response.');
    }
    try {
      _requireGuid(value, field);
    } on ArgumentError {
      throw FormatException('Invalid $field in server response.');
    }
  }

  Future<Map<String, dynamic>> approve({
    required String projectId,
    required String expectedConcurrencyToken,
    required String validationRunId,
    required bool explicitlyConfirmed,
  }) async {
    _requireGuid(projectId, 'project ID');
    _requireGuid(validationRunId, 'validation run ID');

    if (!explicitlyConfirmed) {
      throw ArgumentError('Explicit approval is required');
    }

    _requireGuid(expectedConcurrencyToken, 'concurrency token');

    final generation = authSession.generation;
    final result = _object(
      await api.post('${_project(projectId)}/approvals', {
        'expectedConcurrencyToken': expectedConcurrencyToken,
        'validationRunId': validationRunId,
      }),
    );

    _validateResponseId(result['revisionId'], 'revision ID');
    _requireMatchingId(
      result['validationRunId'],
      validationRunId,
      'validation run ID',
    );
    if (result.containsKey('projectId')) {
      _requireMatchingId(result['projectId'], projectId, 'project ID');
    }

    _checkSession(generation);
    return result;
  }

  Future<List<Map<String, dynamic>>> getRevisions(String projectId) async {
    _requireGuid(projectId, 'project ID');

    final generation = authSession.generation;
    final result = _list(await api.get('${_project(projectId)}/approvals'));

    final seen = <String>{};
    for (final item in result) {
      _validateResponseId(item['revisionId'], 'revision ID');
      if (!seen.add((item['revisionId'] as String).toLowerCase())) {
        throw const FormatException('Duplicate revision ID in server response.');
      }
      if (item.containsKey('projectId')) {
        _requireMatchingId(item['projectId'], projectId, 'project ID');
      }
    }

    _checkSession(generation);
    return result;
  }

  Future<Map<String, dynamic>> getRevision(
    String projectId,
    String revisionId,
  ) async {
    _requireGuid(projectId, 'project ID');
    _requireGuid(revisionId, 'revision ID');

    final generation = authSession.generation;
    final result = _object(
      await api.get('${_project(projectId)}/approvals/$revisionId'),
    );

    _requireMatchingId(result['revisionId'], revisionId, 'revision ID');
    if (result.containsKey('projectId')) {
      _requireMatchingId(result['projectId'], projectId, 'project ID');
    }

    _checkSession(generation);
    return result;
  }

  Future<Map<String, dynamic>> createExport(
    String projectId,
    String revisionId,
  ) async {
    _requireGuid(projectId, 'project ID');
    _requireGuid(revisionId, 'revision ID');

    final generation = authSession.generation;
    final result = _object(
      await api.post(
        '${_project(projectId)}/exports/from-revision/$revisionId',
        {},
      ),
    );

    _validateResponseId(result['exportId'], 'export ID');
    if (result.containsKey('projectId')) {
      _requireMatchingId(result['projectId'], projectId, 'project ID');
    }
    _requireMatchingId(
      result['approvedRevisionId'],
      revisionId,
      'approved revision ID',
    );

    _checkSession(generation);
    return result;
  }

  Future<List<Map<String, dynamic>>> getExports(String projectId) async {
    _requireGuid(projectId, 'project ID');

    final generation = authSession.generation;
    final result = _list(await api.get('${_project(projectId)}/exports'));

    final seen = <String>{};
    for (final item in result) {
      _validateResponseId(item['exportId'], 'export ID');
      if (!seen.add((item['exportId'] as String).toLowerCase())) {
        throw const FormatException('Duplicate export ID in server response.');
      }
      if (item.containsKey('projectId')) {
        _requireMatchingId(item['projectId'], projectId, 'project ID');
      }
      if (item.containsKey('approvedRevisionId')) {
        _validateResponseId(item['approvedRevisionId'], 'approved revision ID');
      }
    }

    _checkSession(generation);
    return result;
  }

  Future<Map<String, dynamic>> getExport(
    String projectId,
    String exportId,
  ) async {
    _requireGuid(projectId, 'project ID');
    _requireGuid(exportId, 'export ID');

    final generation = authSession.generation;
    final result = _object(
      await api.get('${_project(projectId)}/exports/$exportId'),
    );

    _requireMatchingId(result['exportId'], exportId, 'export ID');
    if (result.containsKey('projectId')) {
      _requireMatchingId(result['projectId'], projectId, 'project ID');
    }

    if (result.containsKey('approvedRevisionId')) {
      _validateResponseId(result['approvedRevisionId'], 'approved revision ID');
    }

    _checkSession(generation);
    return result;
  }

  Future<List<int>> downloadExport(String projectId, String exportId) async {
    _requireGuid(projectId, 'project ID');
    _requireGuid(exportId, 'export ID');

    final generation = authSession.generation;
    final bytes = await api.getBytes(
      '${_project(projectId)}/exports/$exportId/download',
    );
    _checkSession(generation);

    if (bytes.length < 4 ||
        bytes[0] != 0x50 ||
        bytes[1] != 0x4B ||
        bytes[2] != 0x03 ||
        bytes[3] != 0x04) {
      throw const FormatException('Invalid ZIP archive response');
    }

    return bytes;
  }
}
