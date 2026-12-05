import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/auth/session_tab_sync.dart';

void main() {
  late AuthSession session;
  late StreamController<void> incoming;
  late SessionTabSync sync;
  late int publications;

  setUp(() {
    session = AuthSession();
    incoming = StreamController<void>(sync: true);
    publications = 0;

    sync = SessionTabSync(
      session: session,
      incoming: incoming.stream,
      publish: () => publications++,
    );
  });

  tearDown(() async {
    await sync.dispose();
    await incoming.close();
    session.dispose();
  });

  void startBrowserSession() {
    session.startBrowserSession(
      'test-user',
      'test-access',
      DateTime.now().add(const Duration(minutes: 5)),
      'test-csrf',
    );
  }

  test('Local session changes publish invalidation signals', () {
    startBrowserSession();
    expect(publications, 1);

    session.confirmBrowserLogout(session.generation);
    session.signOut();
    expect(publications, 2);
  });

  test('Remote session change clears all local credentials', () {
    startBrowserSession();
    final generation = session.generation;

    incoming.add(null);

    expect(session.authenticated, isFalse);
    expect(session.token, isNull);
    expect(session.refreshToken, isNull);
    expect(session.csrfToken, isNull);
    expect(session.browserUserId, isNull);
    expect(session.accessExpiresAt, isNull);
    expect(session.generation, generation + 1);
  });

  test('Remote invalidation is not broadcast back', () {
    startBrowserSession();
    expect(publications, 1);

    incoming.add(null);
    expect(publications, 1);

    incoming.add(null);
    expect(publications, 1);
  });

  test('Access token rotation does not invalidate other tabs', () {
    startBrowserSession();

    expect(
      session.refreshBrowserSession(
        session.generation,
        'rotated-access',
        DateTime.now().add(const Duration(minutes: 10)),
        'rotated-csrf',
      ),
      isTrue,
    );

    expect(publications, 1);
    expect(session.token, 'rotated-access');
  });

  test('Remote invalidation rejects stale refresh responses', () {
    startBrowserSession();
    final oldGeneration = session.generation;

    incoming.add(null);

    expect(
      session.refreshBrowserSession(
        oldGeneration,
        'stale-access',
        DateTime.now().add(const Duration(minutes: 10)),
        'stale-csrf',
      ),
      isFalse,
    );

    expect(session.authenticated, isFalse);
  });

  test('Remote signal invalidates pending signed-out operations', () {
    final generation = session.generation;

    incoming.add(null);

    expect(session.generation, generation + 1);
    expect(session.authenticated, isFalse);
    expect(publications, 0);
  });

  test('Normal startup restoration does not invalidate other tabs', () async {
    await sync.runInitialRestore(() async {
      startBrowserSession();
    });

    expect(session.authenticated, isTrue);
    expect(publications, 0);

    session.confirmBrowserLogout(session.generation);
    session.signOut();
    expect(publications, 1);
  });

  test('Remote invalidation remains active during startup', () async {
    final pending = Completer<void>();

    final restoring = sync.runInitialRestore(() async {
      final generation = session.generation;

      await pending.future;

      if (session.generation == generation) {
        startBrowserSession();
      }
    });

    incoming.add(null);
    pending.complete();

    await restoring;

    expect(session.authenticated, isFalse);
    expect(session.token, isNull);
    expect(publications, 0);

    startBrowserSession();

    expect(session.authenticated, isTrue);
    expect(publications, 1);
  });

  test('Startup failure does not disable future publications', () async {
    await expectLater(
      sync.runInitialRestore(() async {
        throw StateError('Startup failed');
      }),
      throwsStateError,
    );

    startBrowserSession();
    expect(publications, 1);
  });

  test('Passive browser expiry does not invalidate other tabs', () {
    startBrowserSession();
    expect(publications, 1);

    session.signOut(expired: true);

    expect(session.authenticated, isFalse);
    expect(session.phase, AuthSessionPhase.expired);
    expect(publications, 1);
  });

  test('Repeated signed-out invalidation does not broadcast', () {
    session.signOut();
    session.signOut();

    expect(session.authenticated, isFalse);
    expect(publications, 0);
  });

  test('Non-browser sessions do not broadcast', () {
    session.signIn('demo-token');
    expect(publications, 0);

    session.signOut();
    expect(publications, 0);

    session.startSession(
      accessToken: 'native-access',
      refreshToken: 'native-refresh',
      accessExpiresAt: DateTime.now().add(const Duration(minutes: 5)),
    );

    expect(publications, 0);

    session.signOut();
    expect(publications, 0);
  });

  test('Expiry followed by local sign-out remains silent', () {
    startBrowserSession();

    session.signOut(expired: true);
    session.signOut();

    expect(publications, 1);
    expect(session.authenticated, isFalse);
  });

  test('Remote invalidation clears browser publication state', () {
    startBrowserSession();

    incoming.add(null);
    session.signOut();

    expect(publications, 1);

    startBrowserSession();
    expect(publications, 2);
  });

  test('Local browser sign-out without confirmation stays silent', () {
    startBrowserSession();

    session.signOut();

    expect(publications, 1);
    expect(session.authenticated, isFalse);
  });

  test('Stale browser logout confirmation cannot publish', () {
    startBrowserSession();
    final oldGeneration = session.generation;

    startBrowserSession();
    session.confirmBrowserLogout(oldGeneration);

    expect(publications, 2);
    expect(session.authenticated, isTrue);
  });

  test('Confirmed logout without browser credentials stays silent', () {
    session.confirmBrowserLogout(session.generation);

    expect(publications, 0);
  });
}
