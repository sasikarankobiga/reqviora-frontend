import '../../privacy/domain/privacy_models.dart';

class ReconciliationReport {
  const ReconciliationReport({
    required this.orderId,
    required this.orderNumber,
    required this.projectId,
    required this.status,
    required this.amountMinor,
    required this.currency,
    required this.revision,
    required this.findings,
    required this.availableActions,
    this.legacy = false,
  });
  final String orderId, orderNumber, projectId, status, currency, revision;
  final num amountMinor;
  final List<String> findings, availableActions;
  final bool legacy;
  factory ReconciliationReport.fromJson(
    Map<String, dynamic> j, {
    bool legacy = false,
  }) => ReconciliationReport(
    orderId: _text(j, 'orderId'),
    orderNumber: _text(j, 'orderNumber'),
    projectId: _text(j, 'projectId'),
    status: _text(j, 'status'),
    amountMinor: legacy ? _number(j, 'amount') : _integer(j, 'amountMinor'),
    currency: _text(j, 'currency'),
    revision: legacy ? (j['revision'] as String? ?? '') : _text(j, 'revision'),
    findings: _strings(j, 'findings'),
    availableActions: legacy ? const [] : _strings(j, 'availableActions'),
    legacy: legacy,
  );
}

class StorageInspectionItem {
  const StorageInspectionItem({
    required this.objectId,
    required this.modifiedAt,
    required this.state,
    this.firstObservedAt,
    this.reviewDueAt,
  });
  final String objectId, state;
  final DateTime modifiedAt;
  final DateTime? firstObservedAt, reviewDueAt;
  factory StorageInspectionItem.fromJson(Map<String, dynamic> j) =>
      StorageInspectionItem(
        objectId: _text(j, 'objectId'),
        modifiedAt: _date(j, 'modifiedAt'),
        state: _text(j, 'state'),
        firstObservedAt: _nullableDate(j, 'firstObservedAt'),
        reviewDueAt: _nullableDate(j, 'reviewDueAt'),
      );
}

class StorageInspection {
  const StorageInspection({
    required this.day,
    required this.scope,
    required this.truncated,
    required this.ignored,
    required this.quarantineRecorded,
    required this.deletionEnabled,
    required this.objects,
  });
  final String day, scope;
  final bool truncated, quarantineRecorded, deletionEnabled;
  final int ignored;
  final List<StorageInspectionItem> objects;
  factory StorageInspection.fromJson(Map<String, dynamic> j) {
    final rows = j['objects'];
    if (rows is! List) throw const FormatException('Invalid storage objects.');
    return StorageInspection(
      day: _text(j, 'day'),
      scope: _text(j, 'scope'),
      truncated: j['truncated'] == true,
      ignored: _integer(j, 'ignored'),
      quarantineRecorded: j['quarantineRecorded'] == true,
      deletionEnabled: j['deletionEnabled'] == true,
      objects: rows
          .map(
            (x) => StorageInspectionItem.fromJson(
              Map<String, dynamic>.from(x as Map),
            ),
          )
          .toList(),
    );
  }
}

class StorageInspectionPage {
  const StorageInspectionPage(this.inspection, this.nextCursor);
  final StorageInspection inspection;
  final String? nextCursor;
  factory StorageInspectionPage.fromJson(Map<String, dynamic> j) =>
      StorageInspectionPage(
        StorageInspection.fromJson(
          Map<String, dynamic>.from(j['inspection'] as Map),
        ),
        j['nextCursor'] as String?,
      );
}

class StorageHistory {
  const StorageHistory({
    required this.objectId,
    required this.scope,
    required this.day,
    required this.version,
    required this.firstObservedAt,
    required this.protected,
    required this.events,
  });
  final String objectId, scope, day, version;
  final DateTime firstObservedAt;
  final bool protected;
  final List<Map<String, dynamic>> events;
  factory StorageHistory.fromJson(Map<String, dynamic> j) {
    final events = j['events'];
    if (events is! List) throw const FormatException('Invalid history.');
    return StorageHistory(
      objectId: _text(j, 'objectId'),
      scope: _text(j, 'scope'),
      day: _text(j, 'day'),
      version: _text(j, 'version'),
      firstObservedAt: _date(j, 'firstObservedAt'),
      protected: j['protected'] == true,
      events: events.map((x) => Map<String, dynamic>.from(x as Map)).toList(),
    );
  }
}

class AdminPrivacyPageData {
  const AdminPrivacyPageData(this.items, this.offset, this.limit);
  final List<PrivacyReceipt> items;
  final int offset, limit;
}

String _text(Map<String, dynamic> j, String key) {
  final v = j[key];
  if (v is! String || v.isEmpty) throw FormatException('Invalid $key');
  return v;
}

int _integer(Map<String, dynamic> j, String key) {
  final v = j[key];
  if (v is! int || v < 0) throw FormatException('Invalid $key');
  return v;
}

num _number(Map<String, dynamic> j, String key) {
  final v = j[key];
  if (v is! num || v < 0) throw FormatException('Invalid $key');
  return v;
}

List<String> _strings(Map<String, dynamic> j, String key) {
  final v = j[key];
  if (v is! List || v.any((x) => x is! String)) {
    throw FormatException('Invalid $key');
  }
  return List<String>.from(v);
}

DateTime _date(Map<String, dynamic> j, String key) {
  final v = j[key];
  final d = v is String ? DateTime.tryParse(v) : null;
  if (d == null) throw FormatException('Invalid $key');
  return d.toUtc();
}

DateTime? _nullableDate(Map<String, dynamic> j, String key) =>
    j[key] == null ? null : _date(j, key);
