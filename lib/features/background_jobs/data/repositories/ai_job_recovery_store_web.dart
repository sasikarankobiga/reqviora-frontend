// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;
import 'ai_job_recovery_store.dart';

class BrowserAiJobRecoveryStore implements AiJobRecoveryStore {
  static final _guid = RegExp(
    r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
  );
  String _key(String userId) => 'reqviora.ai-job.v1.$userId';

  @override
  AiJobRecovery? load(String userId) {
    if (!_guid.hasMatch(userId)) return null;
    final raw = html.window.localStorage[_key(userId)];
    if (raw == null) return null;
    try {
      final value = jsonDecode(raw);
      if (value is! Map ||
          value['jobId'] is! String ||
          value['projectId'] is! String ||
          !_guid.hasMatch(value['jobId'] as String) ||
          !_guid.hasMatch(value['projectId'] as String)) {
        clear(userId);
        return null;
      }
      return AiJobRecovery(
        jobId: value['jobId'] as String,
        projectId: value['projectId'] as String,
      );
    } on FormatException {
      clear(userId);
      return null;
    }
  }

  @override
  void save(String userId, AiJobRecovery recovery) {
    if (!_guid.hasMatch(userId) ||
        !_guid.hasMatch(recovery.jobId) ||
        !_guid.hasMatch(recovery.projectId)) {
      return;
    }
    html.window.localStorage[_key(userId)] = jsonEncode({
      'jobId': recovery.jobId,
      'projectId': recovery.projectId,
    });
  }

  @override
  void clear(String userId) {
    if (_guid.hasMatch(userId)) html.window.localStorage.remove(_key(userId));
  }
}

AiJobRecoveryStore createAiJobRecoveryStore() => BrowserAiJobRecoveryStore();
