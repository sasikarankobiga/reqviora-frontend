import 'dart:async';
import 'dart:convert';

import 'studio_job_recovery_stub.dart'
    if (dart.library.js_interop) 'studio_job_recovery_web.dart'
    as storage;

part 'studio_pending_submission.dart';

/// Opaque recovery metadata for one account and project. The server verifies access.
class StudioJobRecovery {
  StudioJobRecovery(String? account, String projectId, int generation)
    : _scope = _receiptScope(account, projectId),
      _submissionKey = '$generation:${_receiptScope(account, projectId)}';

  static final _guid = RegExp(
    r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );
  static bool _validId(String value) =>
      _guid.hasMatch(value) && value != '00000000-0000-0000-0000-000000000000';
  static const _lifetime = Duration(hours: 24);
  static final _submissions = <String>{};

  final String? _scope;
  final String _submissionKey;

  static String? _receiptScope(String? account, String projectId) =>
      account != null && _validId(account) && _validId(projectId)
          ? '${account.toLowerCase()}:${projectId.toLowerCase()}'
          : null;

  String get _key => 'reqviora:builder-job:v1:$_scope';
  String get _legacyKey => 'reqviora.studio.job.v1:$_scope';

  bool beginSubmission() =>
      _scope != null && _submissions.add(_submissionKey);
  void endSubmission() {
    if (_scope != null) _submissions.remove(_submissionKey);
  }

  Future<bool?> withBrowserLock(Future<void> Function() action) =>
      _scope == null
          ? Future<bool?>.value(null)
          : storage.withLock('reqviora:builder-lock:v1:$_scope', action);

  Stream<void> get changes =>
      _scope == null ? const Stream.empty() : storage.watch(_key, _pendingKey);

  String? read() {
    if (_scope == null) return null;
    try {
      final raw = storage.read(_key);
      if (raw == null) {
        final legacy = storage.read(_legacyKey);
        if (legacy == null) return null;
        if (!_validId(legacy)) {
          storage.remove(_legacyKey);
          return null;
        }
        // Earlier receipts had no timestamp. Retire the old key on migration.
        _write(legacy);
        return legacy;
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      try {
        if (jsonDecode(raw)
            case {'id': final String id, 'expires': final int expires}
            when _validId(id) &&
                expires > now &&
                expires - now <= _lifetime.inMilliseconds) {
          return id;
        }
      } on FormatException {
        // A malformed receipt can be removed just like an expired one.
      }
      _remove();
    } catch (_) {
      // Storage may be unavailable. The running UI can still use its job ID.
    }
    return null;
  }

  void remember(String id) {
    if (_scope == null || !_validId(id)) return;
    try {
      _write(id);
    } catch (_) {
      // Browser storage is optional.
    }
  }

  void clear(String id) {
    if (_scope == null || read() != id) return;
    try {
      _remove();
    } catch (_) {
      // Saving and cancellation can finish even if storage is blocked.
    }
  }

  void _write(String id) {
    storage.write(
      _key,
      jsonEncode({
        'id': id,
        'expires': DateTime.now().add(_lifetime).millisecondsSinceEpoch,
      }),
    );
    storage.remove(_legacyKey);
  }

  void _remove() {
    storage.remove(_legacyKey);
    storage.remove(_key);
  }
}
