class AiUsageGroup {
  const AiUsageGroup({
    required this.provider,
    required this.operation,
    required this.attempts,
    required this.successfulHttpResponses,
    required this.unresolved,
    required this.attemptsWithReportedTotal,
    this.reportedTotalTokens,
  });
  final String provider;
  final String operation;
  final int attempts;
  final int successfulHttpResponses;
  final int unresolved;
  final int attemptsWithReportedTotal;
  final int? reportedTotalTokens;
  factory AiUsageGroup.fromJson(Map<String, dynamic> j) => AiUsageGroup(
    provider: _text(j, 'provider'),
    operation: _text(j, 'operation'),
    attempts: _integer(j, 'attempts'),
    successfulHttpResponses: _integer(j, 'successfulHttpResponses'),
    unresolved: _integer(j, 'unresolved'),
    attemptsWithReportedTotal: _integer(j, 'attemptsWithReportedTotal'),
    reportedTotalTokens: _nullableInteger(j, 'reportedTotalTokens'),
  );
}

class AiUsageWindow {
  const AiUsageWindow({
    required this.from,
    required this.to,
    required this.groups,
  });
  final DateTime from;
  final DateTime to;
  final List<AiUsageGroup> groups;
  factory AiUsageWindow.fromJson(Map<String, dynamic> j) {
    final groups = j['groups'];
    if (groups is! List) throw const FormatException('Invalid usage groups.');
    return AiUsageWindow(
      from: _date(j, 'from'),
      to: _date(j, 'to'),
      groups: groups
          .map(
            (x) => AiUsageGroup.fromJson(Map<String, dynamic>.from(x as Map)),
          )
          .toList(),
    );
  }
}

class AiQuota {
  const AiQuota({
    required this.partition,
    required this.windowSeconds,
    required this.apiRequests,
    required this.aiSubmissions,
    required this.stitchRequests,
    required this.rateLimitMode,
    this.projectTokenLimit,
    this.remainingProjectTokens,
  });
  final String partition;
  final int windowSeconds;
  final int apiRequests;
  final int aiSubmissions;
  final int stitchRequests;
  final String rateLimitMode;
  final int? projectTokenLimit;
  final int? remainingProjectTokens;
  factory AiQuota.fromJson(Map<String, dynamic> j) => AiQuota(
    partition: _text(j, 'partition'),
    windowSeconds: _integer(j, 'windowSeconds'),
    apiRequests: _integer(j, 'apiRequests'),
    aiSubmissions: _integer(j, 'aiSubmissions'),
    stitchRequests: _integer(j, 'stitchRequests'),
    rateLimitMode: _text(j, 'rateLimitMode'),
    projectTokenLimit: _nullableInteger(j, 'projectTokenLimit'),
    remainingProjectTokens: _nullableInteger(j, 'remainingProjectTokens'),
  );
}

class AiUsageAttempt {
  const AiUsageAttempt({
    required this.id,
    required this.userId,
    required this.projectId,
    required this.requestId,
    required this.provider,
    required this.operation,
    required this.outcome,
    required this.startedAt,
    this.jobId,
    this.httpStatus,
    this.finishedAt,
    this.inputTokens,
    this.outputTokens,
    this.totalTokens,
  });
  final String id, userId, projectId, requestId, provider, operation, outcome;
  final String? jobId;
  final int? httpStatus, inputTokens, outputTokens, totalTokens;
  final DateTime startedAt;
  final DateTime? finishedAt;
  factory AiUsageAttempt.fromJson(Map<String, dynamic> j) => AiUsageAttempt(
    id: _text(j, 'id'),
    userId: _text(j, 'userId'),
    projectId: _text(j, 'projectId'),
    requestId: _text(j, 'requestId'),
    provider: _text(j, 'provider'),
    operation: _text(j, 'operation'),
    outcome: _text(j, 'outcome'),
    jobId: j['jobId'] as String?,
    httpStatus: _nullableInteger(j, 'httpStatus'),
    startedAt: _date(j, 'startedAt'),
    finishedAt: _nullableDate(j, 'finishedAt'),
    inputTokens: _nullableInteger(j, 'inputTokens'),
    outputTokens: _nullableInteger(j, 'outputTokens'),
    totalTokens: _nullableInteger(j, 'totalTokens'),
  );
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

int? _nullableInteger(Map<String, dynamic> j, String key) =>
    j[key] == null ? null : _integer(j, key);
DateTime _date(Map<String, dynamic> j, String key) {
  final v = j[key];
  final d = v is String ? DateTime.tryParse(v) : null;
  if (d == null) throw FormatException('Invalid $key');
  return d.toUtc();
}

DateTime? _nullableDate(Map<String, dynamic> j, String key) =>
    j[key] == null ? null : _date(j, key);
