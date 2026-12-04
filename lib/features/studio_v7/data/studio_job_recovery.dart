 Varmitha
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

import 'dart:convert';
import 'studio_job_recovery_stub.dart'
    if (dart.library.html) 'studio_job_recovery_web.dart' as storage;

/// Only an opaque job ID is retained, per account/project in this browser tab.
/// The authenticated API still verifies ownership and project identity.
class StudioJobRecovery {
  static final _guid = RegExp(r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$');
  static String? key(String? user, String project) =>
      user != null && _guid.hasMatch(user) && _guid.hasMatch(project)
          ? 'reqviora:builder-job:v1:${user.toLowerCase()}:${project.toLowerCase()}'
          : null;

  static String? read(String? key) {
    if (key == null) return null;
    try {
      final raw = storage.read(key);
      if (raw == null) return null;
      final data = jsonDecode(raw);
      if (data is Map && data['id'] is String && _guid.hasMatch(data['id'] as String) &&
          data['expires'] is int &&
          (data['expires'] as int) > DateTime.now().millisecondsSinceEpoch) {
        return data['id'] as String;
      }
      storage.remove(key);
    } catch (_) { /* Recovery is optional; never break the authenticated UI. */ }
    return null;
  }

  static void remember(String? key, String id) {
    if (key == null || !_guid.hasMatch(id)) return;
    try {
      storage.write(key, jsonEncode({'id': id,
        'expires': DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch}));
    } catch (_) { /* Storage may be blocked. */ }
  }

  static void clear(String? key, String id) {
    if (key != null && read(key) == id) {
      try { storage.remove(key); } catch (_) { /* Best effort. */ }
 develop
    }
  }
}
