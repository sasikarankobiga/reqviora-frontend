import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery.dart';
import 'package:web/web.dart' as web;

const account = '11111111-1111-4111-8111-111111111111';
const project = '22222222-2222-4222-8222-222222222222';
const operation = '33333333-3333-4333-8333-333333333333';
const job = '44444444-4444-4444-8444-444444444444';
const other = '55555555-5555-4555-8555-555555555555';
const pendingKey = 'reqviora:builder-pending:v1:$account:$project';
const lockName = 'reqviora:builder-lock:v1:$account:$project';

void registerStudioRecoveryCheck() {
  testWidgets(
    'A second browsing context cannot submit while the origin lock is held',
    (_) async {
      final frame = web.HTMLIFrameElement();
      web.document.body!.appendChild(frame);
      addTearDown(() => frame.remove());
      addTearDown(() => web.window.localStorage.removeItem(pendingKey));
      final opened = StudioJobRecovery(account, project, 1);
      final acquired = Completer<void>();
      final interrupted = Completer<void>();
      final first = opened.withBrowserLock(() async {
        expect(opened.rememberPendingKey(operation), isTrue);
        acquired.complete();
        await interrupted.future;
      });

      try {
        await acquired.future.timeout(const Duration(seconds: 5));
        final navigator = frame.contentWindow!.navigator;
        final second =
            await navigator.locks
                .request(
                  lockName,
                  web.LockOptions(ifAvailable: true),
                  ((web.Lock? lock) => (lock != null).toJS).toJS,
                )
                .toDart;
        expect(second, isNotNull);
        expect((second! as JSBoolean).toDart, isFalse);
        expect(
          frame.contentWindow!.localStorage.getItem(pendingKey),
          operation,
        );
      } finally {
        interrupted.complete();
        expect(await first, isTrue);
      }
      final reopened = StudioJobRecovery(account, project, 2);
      expect(reopened.readPendingKey(), operation);
      expect(StudioJobRecovery(other, project, 2).readPendingKey(), isNull);
      expect(
        await reopened.withBrowserLock(() async {
          expect(reopened.acknowledgePending(operation, job), isTrue);
        }),
        isTrue,
      );
      addTearDown(() => reopened.clear(job));
      expect(reopened.readPendingKey(), isNull);
      expect(StudioJobRecovery(account, project, 3).read(), job);
      expect(StudioJobRecovery(account, other, 3).read(), isNull);
    },
  );
}
