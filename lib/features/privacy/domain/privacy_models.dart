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
    this.executionAttempts = 0,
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
  final int executionAttempts;

  bool get canDownload => kind == 'export' && status == 'ready';
  bool get canCancel =>
      kind == 'deletion' &&
      executionAttempts == 0 &&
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
      'rejected',
      'cancelled',
    }),
    requestedAt: _date(json, 'requestedAt'),
    updatedAt: _date(json, 'updatedAt'),
    expiresAt: _nullableDate(json, 'expiresAt'),
    executeAfterAt: _nullableDate(json, 'executeAfterAt'),
    revision: _string(json, 'revision'),
    executionEnabled: json['executionEnabled'] == true,
    executionAttempts:
        json['executionAttempts'] is int ? json['executionAttempts'] as int : 0,
  );
}

class DeletionReadiness {
  const DeletionReadiness({
    required this.blockingReasons,
    required this.ownedProjects,
    this.activeRequestId,
  });

  final String? activeRequestId;
  final List<String> blockingReasons;
  final List<DeletionOwnedProject> ownedProjects;

  factory DeletionReadiness.fromJson(Map<String, dynamic> json) =>
      DeletionReadiness(
        activeRequestId:
            json['activeRequestId'] == null
                ? null
                : _string(json, 'activeRequestId'),
        blockingReasons: _strings(json, 'blockingReasons'),
        ownedProjects: _maps(
          json,
          'ownedProjects',
        ).map(DeletionOwnedProject.fromJson).toList(growable: false),
      );
}

class DeletionOwnedProject {
  const DeletionOwnedProject({
    required this.projectId,
    required this.projectName,
    required this.shared,
    this.transferStatus,
    required this.candidates,
  });

  final String projectId;
  final String projectName;
  final bool shared;
  final String? transferStatus;
  final List<DeletionTransferCandidate> candidates;

  factory DeletionOwnedProject.fromJson(Map<String, dynamic> json) =>
      DeletionOwnedProject(
        projectId: _string(json, 'projectId'),
        projectName: _string(json, 'projectName'),
        shared: json['shared'] == true,
        transferStatus:
            json['transferStatus'] == null
                ? null
                : _oneOf(json, 'transferStatus', const {
                  'proposed',
                  'accepted',
                }),
        candidates: _maps(
          json,
          'candidates',
        ).map(DeletionTransferCandidate.fromJson).toList(growable: false),
      );
}

class DeletionTransferCandidate {
  const DeletionTransferCandidate({
    required this.userId,
    required this.displayName,
    required this.role,
  });
  final String userId;
  final String displayName;
  final String role;

  factory DeletionTransferCandidate.fromJson(Map<String, dynamic> json) =>
      DeletionTransferCandidate(
        userId: _string(json, 'userId'),
        displayName: _string(json, 'displayName'),
        role: _string(json, 'role'),
      );
}

class OwnershipTransferReceipt {
  const OwnershipTransferReceipt({
    required this.id,
    required this.privacyRequestId,
    required this.projectId,
    required this.projectName,
    required this.currentOwnerId,
    required this.recipientId,
    required this.status,
    required this.revision,
  });
  final String id, privacyRequestId, projectId, currentOwnerId, recipientId;
  final String status, revision, projectName;

  factory OwnershipTransferReceipt.fromJson(Map<String, dynamic> json) =>
      OwnershipTransferReceipt(
        id: _string(json, 'id'),
        privacyRequestId: _string(json, 'privacyRequestId'),
        projectId: _string(json, 'projectId'),
        projectName: _string(json, 'projectName'),
        currentOwnerId: _string(json, 'currentOwnerId'),
        recipientId: _string(json, 'recipientId'),
        status: _oneOf(json, 'status', const {
          'proposed',
          'accepted',
          'cancelled',
        }),
        revision: _string(json, 'revision'),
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

List<String> _strings(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException('Invalid $key');
  }
  return value.cast<String>().toList(growable: false);
}

List<Map<String, dynamic>> _maps(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List || value.any((item) => item is! Map)) {
    throw FormatException('Invalid $key');
  }
  return value
      .map((item) => Map<String, dynamic>.from(item as Map))
      .toList(growable: false);
}
