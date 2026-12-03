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
    }
  }
}
