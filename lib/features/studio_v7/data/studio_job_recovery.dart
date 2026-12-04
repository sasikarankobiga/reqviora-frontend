import '../../workspace/domain/blueprint_recovery_storage_stub.dart'
    if (dart.library.html) '../../workspace/domain/blueprint_recovery_storage_web.dart'
    as storage;

final _guid = RegExp(r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$');
final _submissions = <String>{};

/// One browser-tab receipt per account and project. Values are opaque job UUIDs.
class StudioJobRecovery {
  StudioJobRecovery(String? account, String projectId, int generation)
    : _persistentKey =
          account != null &&
                  _guid.hasMatch(account) &&
                  _guid.hasMatch(projectId)
              ? 'reqviora.studio.job.v1:${account.toLowerCase()}:${projectId.toLowerCase()}'
              : null,
      _submissionKey = '$generation:${projectId.toLowerCase()}';

  final String? _persistentKey;
  final String _submissionKey;

  bool beginSubmission() => _submissions.add(_submissionKey);
  void endSubmission() => _submissions.remove(_submissionKey);

  String? read() {
    final key = _persistentKey;
    if (key == null) return null;
    try {
      final id = storage.read(key);
      return id != null && _guid.hasMatch(id) ? id : null;
    } on Exception {
      return null;
    }
  }

  void remember(String id) {
    final key = _persistentKey;
    if (key == null || !_guid.hasMatch(id)) return;
    try {
      storage.write(key, id);
    } on Exception {
      // Browsers may deny storage. The running screen can still poll the ID.
    }
  }

  void clear(String id) {
    final key = _persistentKey;
    if (key == null || read() != id) return;
    try {
      storage.remove(key);
    } on Exception {
      // Do not block saving or cancellation when browser storage is disabled.
    }
  }
}
