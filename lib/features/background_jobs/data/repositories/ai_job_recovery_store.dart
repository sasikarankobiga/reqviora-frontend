class AiJobRecovery {
  const AiJobRecovery({required this.jobId, required this.projectId});
  final String jobId;
  final String projectId;
}

abstract interface class AiJobRecoveryStore {
  AiJobRecovery? load(String userId);
  void save(String userId, AiJobRecovery recovery);
  void clear(String userId);
}
