part of 'studio_job_recovery.dart';

extension StudioPendingSubmission on StudioJobRecovery {
  String get _pendingKey => 'reqviora:builder-pending:v1:$_scope';

  String? readPendingKey() {
    if (_scope == null) return null;
    try {
      final value = storage.read(_pendingKey);
      if (value == null) return null;
      if (!StudioJobRecovery._guid.hasMatch(value)) {
        return null;
      }
      return value;
    } catch (_) {
      return null;
    }
  }

  bool rememberPendingKey(String key) {
    if (_scope == null || !StudioJobRecovery._guid.hasMatch(key)) {
      return false;
    }
    try {
      final existing = storage.read(_pendingKey);
      if (existing != null && existing != key) return false;
      storage.write(_pendingKey, key);
      return storage.read(_pendingKey) == key;
    } catch (_) {
      return false;
    }
  }

  bool acknowledgePending(String key, String jobId) {
    if (_scope == null ||
        readPendingKey() != key ||
        !StudioJobRecovery._guid.hasMatch(jobId)) {
      return false;
    }

    remember(jobId);

    if (read() != jobId) return false;

    try {
      storage.remove(_pendingKey);
      return storage.read(_pendingKey) == null;
    } catch (_) {
      return false;
    }
  }
}
