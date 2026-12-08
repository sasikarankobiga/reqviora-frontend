import '../../../../core/network/api_client.dart';
import '../../../privacy/domain/privacy_models.dart';
import '../../domain/admin_release_models.dart';

class AdminReleaseRepository {
  AdminReleaseRepository(this._api);
  final ApiClient _api;
  final Set<String> _active = {};

  Future<AdminPrivacyPageData> deletions({
    int offset = 0,
    int limit = 25,
  }) async {
    _page(offset, limit, 100);
    final data = await _api.get(
      '/api/admin/privacy/deletions?offset=$offset&limit=$limit',
    );
    if (data is! List) {
      throw const FormatException('Invalid deletion response.');
    }
    return AdminPrivacyPageData(
      data.map((x) => PrivacyReceipt.fromJson(_map(x))).toList(),
      offset,
      limit,
    );
  }

  Future<PrivacyReceipt> approve(PrivacyReceipt receipt) =>
      _review(receipt, 'approve');

  Future<PrivacyReceipt> reject(PrivacyReceipt receipt) =>
      _review(receipt, 'reject');

  Future<PrivacyReceipt> _review(PrivacyReceipt receipt, String action) =>
      _once(
        'review:${receipt.id}',
        () async => PrivacyReceipt.fromJson(
          _map(
            await _api.post(
              '/api/admin/privacy/deletions/${_guid(receipt.id)}/$action',
              {'expectedRevision': _guid(receipt.revision)},
            ),
          ),
        ),
      );

  Future<List<ReconciliationReport>> reconciliation({
    String? projectId,
    int offset = 0,
    int limit = 15,
    bool legacy = false,
  }) async {
    _page(offset, limit, 25);
    final project =
        projectId == null || projectId.isEmpty
            ? ''
            : '&projectId=${_guid(projectId)}';
    final path =
        '/api/admin/billing/reconciliation${legacy ? '/legacy' : ''}?offset=$offset&limit=$limit$project';
    final data = await _api.get(path);
    if (data is! List) {
      throw const FormatException('Invalid reconciliation response.');
    }
    return data
        .map((x) => ReconciliationReport.fromJson(_map(x), legacy: legacy))
        .toList();
  }

  Future<ReconciliationReport> reconciliationOrder(String orderId) async {
    final id = _guid(orderId);
    final report = ReconciliationReport.fromJson(
      _map(await _api.get('/api/admin/billing/reconciliation/$id')),
    );
    if (report.orderId.toLowerCase() != id.toLowerCase()) {
      throw const FormatException(
        'The order report did not match the request.',
      );
    }
    return report;
  }

  Future<String> apply(ReconciliationReport report, String action) {
    if (!report.availableActions.contains(action)) {
      throw ArgumentError('Action is not authorized by the report.');
    }
    return _once('reconcile:${report.orderId}', () async {
      final data = _map(
        await _api.post(
          '/api/admin/billing/reconciliation/${_guid(report.orderId)}/apply',
          {'expectedRevision': _guid(report.revision), 'action': action},
        ),
      );
      return _text(data, 'code');
    });
  }

  Future<StorageInspectionPage> inspectPage({
    required String day,
    bool recordQuarantine = false,
    int pageSize = 100,
    String? cursor,
  }) async {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) {
      throw ArgumentError('Use a UTC date.');
    }
    if (pageSize < 1 ||
        pageSize > 250 ||
        cursor != null && cursor.length > 4096) {
      throw ArgumentError('Invalid storage page.');
    }
    return StorageInspectionPage.fromJson(
      _map(
        await _api.post('/api/admin/storage/orphans/inspect/page', {
          'day': day,
          'recordQuarantine': recordQuarantine,
          'pageSize': pageSize,
          'cursor': cursor,
        }),
      ),
    );
  }

  Future<StorageHistory> history(
    String objectId, {
    int offset = 0,
    int limit = 50,
  }) async {
    if (!RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(objectId)) {
      throw ArgumentError('Invalid object reference.');
    }
    _page(offset, limit, 100);
    return StorageHistory.fromJson(
      _map(
        await _api.get(
          '/api/admin/storage/orphans/history/$objectId?offset=$offset&limit=$limit',
        ),
      ),
    );
  }

  Future<T> _once<T>(String key, Future<T> Function() action) async {
    if (!_active.add(key)) throw StateError('Operation already in progress.');
    try {
      return await action();
    } finally {
      _active.remove(key);
    }
  }

  static Map<String, dynamic> _map(Object? v) {
    if (v is! Map) throw const FormatException('Invalid response.');
    return Map<String, dynamic>.from(v);
  }

  static String _text(Map<String, dynamic> j, String key) {
    final v = j[key];
    if (v is! String || v.isEmpty) throw FormatException('Invalid $key');
    return v;
  }

  static String _guid(String v) {
    if (!RegExp(
      r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
    ).hasMatch(v)) {
      throw ArgumentError('Invalid identifier.');
    }
    return v;
  }

  static void _page(int offset, int limit, int max) {
    if (offset < 0 || limit < 1 || limit > max) {
      throw ArgumentError('Invalid page.');
    }
  }
}
