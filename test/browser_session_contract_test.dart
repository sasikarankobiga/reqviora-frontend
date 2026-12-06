import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/auth/session_tab_sync.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';

const userA = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const userB = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
final csrfA = 'a' * 64;
final csrfB = 'b' * 64;

http.Response session(String user, String access, String csrf) => http.Response(
  jsonEncode({
    'userId': user,
    'accessToken': access,
    'accessTokenExpiresAt':
        DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 5))
            .toIso8601String(),
    'csrfToken': csrf,
  }),
  200,
);

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  ApiClient client(Future<http.Response> Function(http.Request) handler) {
    final api = ApiClient(MockClient(handler), browserSessions: true);
    addTearDown(api.dispose);
    return api;
  }

  test('Browser login keeps the session closed until OTP succeeds', () async {
    var calls = 0;
    final repository = AuthRepository(
      client((request) async {
        expect(request.url.path, '/api/auth/browser/login');
        final body = jsonDecode(request.body) as Map;
        expect(request.headers['authorization'], isNull);
        if (++calls == 1) {
          expect(body.containsKey('otpCode'), isFalse);
          return http.Response('{"title":"One-time password required."}', 401);
        }
        expect(body['otpCode'], '123456');
        return session(userA, 'access', csrfA);
      }),
    );
    await expectLater(
      repository.signIn('test@example.invalid', 'fixture'),
      throwsA(isA<ApiException>()),
    );
    expect(authSession.authenticated, isFalse);
    await repository.signIn(
      'test@example.invalid',
      'fixture',
      otpCode: '123456',
    );
    expect(authSession.authenticated, isTrue);
    expect(authSession.refreshToken, isNull);
  });

  test('Cold start gets CSRF and restores the cookie session', () async {
    final requests = <String>[];
    final api = client((request) async {
      requests.add('${request.method} ${request.url.path}');
      expect(request.headers['authorization'], isNull);
      if (request.method == 'GET') {
        return http.Response(jsonEncode({'csrfToken': csrfA}), 200);
      }
      expect(request.headers['x-csrf-token'], csrfA);
      expect(request.body, isEmpty);
      return session(userA, 'restored', csrfB);
    });
    await api.restoreBrowserSession();
    expect(requests, [
      'GET /api/auth/browser/csrf',
      'POST /api/auth/browser/refresh',
    ]);
    expect(authSession.token, 'restored');
    expect(authSession.csrfToken, csrfB);
    expect(authSession.refreshToken, isNull);
  });

  test('Missing browser cookie stops restoration before refresh', () async {
    final api = client((request) async {
      expect(request.url.path, '/api/auth/browser/csrf');
      return http.Response('', 401);
    });
    await api.restoreBrowserSession();
    expect(authSession.authenticated, isFalse);
  });

  test(
    'Concurrent unauthorized requests rotate once and logout uses the new CSRF',
    () async {
      authSession.startBrowserSession(userA, 'old', DateTime.now(), csrfA);
      final generation = authSession.generation;
      var refreshes = 0;
      final api = client((request) async {
        switch (request.url.path) {
          case '/api/auth/browser/refresh':
            refreshes++;
            expect(request.headers['x-csrf-token'], csrfA);
            expect(request.body, isEmpty);
            return session(userA, 'new', csrfB);
          case '/api/auth/browser/logout':
            expect(request.headers['x-csrf-token'], csrfB);
            expect(request.body, isEmpty);
            return http.Response('', 204);
          default:
            return request.headers['authorization'] == 'Bearer new'
                ? http.Response('{}', 200)
                : http.Response('', 401);
        }
      });
      await Future.wait([api.get('/api/projects'), api.get('/api/users/me')]);
      expect(refreshes, 1);
      expect(authSession.generation, generation);
      await AuthRepository(api).logout();
      expect(authSession.authenticated, isFalse);
      expect(authSession.csrfToken, isNull);
    },
  );

  test('Cross-account refresh never replays a protected request', () async {
    authSession.startBrowserSession(userA, 'old', DateTime.now(), csrfA);
    var protectedCalls = 0;
    final api = client((request) async {
      if (request.url.path == '/api/auth/browser/refresh') {
        return session(userB, 'wrong-account', csrfB);
      }
      protectedCalls++;
      return http.Response('', 401);
    });
    await expectLater(api.get('/api/projects'), throwsA(isA<ApiException>()));
    expect(protectedCalls, 1);
    expect(authSession.authenticated, isFalse);
  });

 feature/thikal-v4-frontend-development
  for (final status in [204, 503]) {
    test('Browser logout publication follows HTTP $status', () async {
      authSession.startBrowserSession(
        userA,
        'test-access',
        DateTime.now().add(const Duration(minutes: 5)),
        csrfA,
      );

      final incoming = StreamController<void>();
      var publications = 0;

      final sync = SessionTabSync(
        session: authSession,
        incoming: incoming.stream,
        publish: () => publications++,
      );

      addTearDown(() async {
        await sync.dispose();
        await incoming.close();
      });

      var requests = 0;

      final repository = AuthRepository(
        client((request) async {
          requests++;
          expect(request.url.path, '/api/auth/browser/logout');
          expect(request.headers['x-csrf-token'], csrfA);
          return http.Response('', status);
        }),
      );

      if (status == 204) {
        await repository.logout();
        expect(publications, 1);
      } else {
        await expectLater(repository.logout(), throwsA(isA<ApiException>()));
        expect(publications, 0);
      }

      expect(requests, 1);
      expect(authSession.authenticated, isFalse);
      expect(authSession.csrfToken, isNull);
      expect(authSession.token, isNull);
    });
  }

  test(
    'Refresh cooldown preserves the browser session and Retry-After',
    () async {
      authSession.startBrowserSession(userA, 'old', DateTime.now(), csrfA);
      var refreshes = 0;
      final api = client((request) async {
        if (request.url.path == '/api/auth/browser/refresh') {
          refreshes++;
          return http.Response('', 429, headers: {'retry-after': '20'});
        }
        return http.Response('', 401);
      });
      for (var attempt = 0; attempt < 2; attempt++) {
        await expectLater(
          api.get('/api/projects'),
          throwsA(
            isA<ApiException>()
                .having((error) => error.statusCode, 'status', 429)
                .having(
                  (error) => error.retryAfter!.inSeconds,
                  'retry seconds',
                  inInclusiveRange(19, 20),
                ),
          ),
        );
      }
      expect(refreshes, 1);
      expect(authSession.browserUserId, userA);
    },
  );

  test(
    'Temporary refresh failure is visible and a later retry can recover',
    () async {
      authSession.startBrowserSession(userA, 'old', DateTime.now(), csrfA);
      var refreshes = 0;
      final api = client((request) async {
        if (request.url.path == '/api/auth/browser/refresh') {
          return ++refreshes == 1
              ? http.Response('', 503)
              : session(userA, 'new', csrfB);
        }
        return request.headers['authorization'] == 'Bearer new'
            ? http.Response('{}', 200)
            : http.Response('', 401);
      });
      await expectLater(
        api.get('/api/projects'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'status',
            503,
          ),
        ),
      );
      expect(authSession.browserUserId, userA);
      expect(await api.get('/api/projects'), isEmpty);
      expect(authSession.token, 'new');
    },
  );
 develop
}
