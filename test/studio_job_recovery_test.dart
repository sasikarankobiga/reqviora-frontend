import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery_stub.dart'
    if (dart.library.html) 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery_web.dart'
    as storage;

const _user = '11111111-1111-1111-1111-111111111111';
const _other = '22222222-2222-2222-2222-222222222222';
const _project = '33333333-3333-3333-3333-333333333333';
const _job = '44444444-4444-4444-4444-444444444444';
const _key = 'reqviora:builder-job:v1:$_user:$_project';
const _legacyKey = 'reqviora.studio.job.v1:$_user:$_project';

void main() {
  tearDown(() {
    storage.remove(_key);
    storage.remove(_legacyKey);
  });

  test(
    'Recovery stores only valid job references and scopes by account and project',
    () {
      final recovery = StudioJobRecovery(_user, _project, 1);
      recovery.remember(_job);
      expect(recovery.read(), _job);
      expect(StudioJobRecovery(_other, _project, 1).read(), isNull);
      expect(StudioJobRecovery(_user, _other, 1).read(), isNull);
      recovery.remember('invalid');
      expect(recovery.read(), _job);
      recovery.clear(_other);
      expect(recovery.read(), _job);
      recovery.clear(_job);
      expect(recovery.read(), isNull);
      final anonymous = StudioJobRecovery(null, _project, 1)..remember(_job);
      expect(anonymous.read(), isNull);
    },
  );

  test('Recovery removes expired and malformed receipts', () {
    final recovery = StudioJobRecovery(_user, _project, 1);
    storage.write(_legacyKey, _other);
    storage.write(_key, jsonEncode({'id': _job, 'expires': 1}));
    expect(recovery.read(), isNull);
    expect(storage.read(_key), isNull);
    expect(storage.read(_legacyKey), isNull);
    storage.write(_key, 'malformed');
    expect(recovery.read(), isNull);
    expect(storage.read(_key), isNull);
  });

  test('A legacy receipt is converted once to an expiring receipt', () {
    storage.write(_legacyKey, _job);
    final recovery = StudioJobRecovery(_user, _project, 1);
    final before = DateTime.now().add(const Duration(hours: 24));
    expect(recovery.read(), _job);
    expect(storage.read(_legacyKey), isNull);
    final raw = storage.read(_key)!;
    final expiry = (jsonDecode(raw) as Map<String, dynamic>)['expires'] as int;
    expect(expiry, greaterThanOrEqualTo(before.millisecondsSinceEpoch));
    expect(StudioJobRecovery(_user, _project, 2).read(), _job);
    expect(storage.read(_key), raw);
  });

  test(
    'Only one pending submission is allowed across widgets for a session and project',
    () {
      final recovery = StudioJobRecovery(_user, _project, 1);
      final reopened = StudioJobRecovery(_user, _project, 1);
      final newSession = StudioJobRecovery(_other, _project, 2);
      addTearDown(recovery.endSubmission);
      addTearDown(newSession.endSubmission);
      expect(recovery.beginSubmission(), isTrue);
      expect(reopened.beginSubmission(), isFalse);
      expect(newSession.beginSubmission(), isTrue);
      recovery.endSubmission();
      expect(reopened.beginSubmission(), isTrue);
    },
  );
}
