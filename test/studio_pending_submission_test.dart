import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery_stub.dart'
    if (dart.library.html) 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery_web.dart'
    as storage;

const account = '11111111-1111-4111-8111-111111111111';
const project = '22222222-2222-4222-8222-222222222222';
const request = '33333333-3333-4333-8333-333333333333';
const job = '44444444-4444-4444-8444-444444444444';
const other = '55555555-5555-4555-8555-555555555555';

void main() {
  late StudioJobRecovery recovery;

  setUp(() {
    recovery = StudioJobRecovery(account, project, 1);
  });

  tearDown(() {
    storage.remove('reqviora:builder-pending:v1:$account:$project');
    storage.remove('reqviora:builder-job:v1:$account:$project');
    storage.remove('reqviora.studio.job.v1:$account:$project');
  });

  test('Pending identity survives recovery object recreation', () {
    expect(recovery.rememberPendingKey(request), isTrue);
    final reopened = StudioJobRecovery(account, project, 2);
    expect(reopened.readPendingKey(), request);
  });

  test('Different request cannot replace unresolved identity', () {
    expect(recovery.rememberPendingKey(request), isTrue);
    expect(recovery.rememberPendingKey(other), isFalse);
    expect(recovery.readPendingKey(), request);
  });

  test('Retry preserves the original request identity', () {
    expect(recovery.rememberPendingKey(request), isTrue);
    expect(recovery.rememberPendingKey(request), isTrue);
    expect(recovery.readPendingKey(), request);
  });

  test('Pending identity is isolated by account and project', () {
    recovery.rememberPendingKey(request);
    expect(StudioJobRecovery(other, project, 1).readPendingKey(), isNull);
    expect(StudioJobRecovery(account, other, 1).readPendingKey(), isNull);
    expect(StudioJobRecovery(null, project, 1).readPendingKey(), isNull);
  });

  test('Invalid acknowledgement preserves pending identity', () {
    recovery.rememberPendingKey(request);
    expect(recovery.acknowledgePending(other, job), isFalse);
    expect(recovery.acknowledgePending(request, 'invalid'), isFalse);
    expect(recovery.readPendingKey(), request);
    expect(recovery.read(), isNull);
  });

  test('Confirmed receipt replaces pending identity', () {
    recovery.rememberPendingKey(request);
    expect(recovery.acknowledgePending(request, job), isTrue);
    expect(recovery.readPendingKey(), isNull);
    expect(recovery.read(), job);
  });

  test('Invalid request identities are rejected', () {
    expect(recovery.rememberPendingKey('invalid'), isFalse);
    expect(recovery.readPendingKey(), isNull);
  });

  test('Empty GUID cannot become a request or job receipt', () {
    const empty = '00000000-0000-0000-0000-000000000000';
    expect(recovery.rememberPendingKey(empty), isFalse);
    expect(recovery.rememberPendingKey(request), isTrue);
    expect(recovery.acknowledgePending(request, empty), isFalse);
    expect(recovery.readPendingKey(), request);
    recovery.remember(empty);
    expect(recovery.read(), isNull);
  });

  test('Pending storage contains only the request identity', () {
    recovery.rememberPendingKey(request);
    expect(
      storage.read('reqviora:builder-pending:v1:$account:$project'),
      request,
    );
  });
}
