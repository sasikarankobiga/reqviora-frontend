class PrivacyReceipt {
  const PrivacyReceipt({
    required this.id,
    required this.userId,
    required this.kind,
    required this.status,
    required this.requestedAt,
    required this.updatedAt,
    required this.revision,
    required this.executionEnabled,
    this.expiresAt,
    this.executeAfterAt,
  });

  final String id;
  final String userId;
  final String kind;
  final String status;
  final DateTime requestedAt;
  final DateTime updatedAt;
  final DateTime? expiresAt;
  final DateTime? executeAfterAt;
  final String revision;
  final bool executionEnabled;

  bool get canDownload => kind == 'export' && status == 'ready';
  bool get canCancel =>
      kind == 'deletion' &&
      (status == 'pending_review' ||
          status == 'approved_hold' ||
          status == 'approved_waiting');

  factory PrivacyReceipt.fromJson(Map<String, dynamic> json) => PrivacyReceipt(
    id: _string(json, 'id'),
    userId: _string(json, 'userId'),
    kind: _oneOf(json, 'kind', const {'export', 'deletion'}),
    status: _oneOf(json, 'status', const {
      'ready',
      'expired',
      'pending_review',
      'approved_hold',
      'approved_waiting',
      'executing',
      'completed',
      'failed',
      'cancelled',
    }),
    requestedAt: _date(json, 'requestedAt'),
    updatedAt: _date(json, 'updatedAt'),
    expiresAt: _nullableDate(json, 'expiresAt'),
    executeAfterAt: _nullableDate(json, 'executeAfterAt'),
    revision: _string(json, 'revision'),
    executionEnabled: json['executionEnabled'] == true,
  );
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Invalid $key');
  }
  return value;
}

String _oneOf(Map<String, dynamic> json, String key, Set<String> values) {
  final value = _string(json, key);
  if (!values.contains(value)) throw FormatException('Invalid $key');
  return value;
}

DateTime _date(Map<String, dynamic> json, String key) {
  final value = json[key];
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) throw FormatException('Invalid $key');
  return parsed.toUtc();
}

DateTime? _nullableDate(Map<String, dynamic> json, String key) =>
    json[key] == null ? null : _date(json, key);
