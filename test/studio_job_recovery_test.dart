import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery.dart';

void main() {
  const user = '11111111-1111-1111-1111-111111111111';
  const other = '22222222-2222-2222-2222-222222222222';
  const project = '33333333-3333-3333-3333-333333333333';
  const job = '44444444-4444-4444-4444-444444444444';
  test('Recovery stores only valid job references and scopes by account and project', () {
    final key = StudioJobRecovery.key(user, project);
    expect(key, isNotNull);
    StudioJobRecovery.remember(key, job);
    expect(StudioJobRecovery.read(key), job);
    expect(StudioJobRecovery.read(StudioJobRecovery.key(other, project)), isNull);
    expect(StudioJobRecovery.read(StudioJobRecovery.key(user, other)), isNull);
    StudioJobRecovery.remember(key, 'invalid');
    expect(StudioJobRecovery.read(key), job);
    StudioJobRecovery.clear(key, other);
    expect(StudioJobRecovery.read(key), job);
    StudioJobRecovery.clear(key, job);
    expect(StudioJobRecovery.read(key), isNull);
    expect(StudioJobRecovery.key(null, project), isNull);
  });
}
