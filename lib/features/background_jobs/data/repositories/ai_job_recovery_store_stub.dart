import 'ai_job_recovery_store.dart';

class UnsupportedAiJobRecoveryStore implements AiJobRecoveryStore {
  @override
  AiJobRecovery? load(String userId) => null;
  @override
  void save(String userId, AiJobRecovery recovery) {}
  @override
  void clear(String userId) {}
}

AiJobRecoveryStore createAiJobRecoveryStore() =>
    UnsupportedAiJobRecoveryStore();
