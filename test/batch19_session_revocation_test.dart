import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';

const userId = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
final csrf = 'a' * 64;
final newCsrf = 'b' * 64;

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final status in [401, 403]) {
    test('Rejected browser refresh $status clears active session', () async {
      authSession.startBrowserSession(
        userId,
        'old-access',
        DateTime.now().add(const Duration(minutes: 5)),
        csrf,
      );

      var protectedCalls = 0;
      var refreshCalls = 0;

      final api = ApiClient(
        MockClient((request) async {
          if (request.url.path == '/api/auth/browser/refresh') {
            refreshCalls++;
            expect(request.headers['x-csrf-token'], csrf);
            return http.Response('', status);
          }

          protectedCalls++;
          expect(request.headers['authorization'], 'Bearer old-access');
          return http.Response('', 401);
        }),
        browserSessions: true,
      );

      addTearDown(api.dispose);

      await expectLater(api.get('/api/projects'), throwsA(isA<ApiException>()));

      expect(refreshCalls, 1);
      expect(protectedCalls, 1);
      expect(authSession.authenticated, isFalse);
      expect(authSession.token, isNull);
      expect(authSession.csrfToken, isNull);
      expect(authSession.refreshToken, isNull);
    });
  }

  test('Temporary refresh failure permits later safe recovery', () async {
    authSession.startBrowserSession(
      userId,
      'old-access',
      DateTime.now().add(const Duration(minutes: 5)),
      csrf,
    );

    final generation = authSession.generation;

    var refreshCalls = 0;
    var protectedCalls = 0;

    final api = ApiClient(
      MockClient((request) async {
        if (request.url.path == '/api/auth/browser/refresh') {
          refreshCalls++;
          expect(request.headers['x-csrf-token'], csrf);

          if (refreshCalls == 1) {
            return http.Response('', 503);
          }

          return http.Response(
            jsonEncode({
              'userId': userId,
              'accessToken': 'new-access',
              'accessTokenExpiresAt':
                  DateTime.now()
                      .toUtc()
                      .add(const Duration(minutes: 5))
                      .toIso8601String(),
              'csrfToken': newCsrf,
            }),
            200,
          );
        }

        protectedCalls++;

        if (request.headers['authorization'] == 'Bearer new-access') {
          return http.Response('{}', 200);
        }

        return http.Response('', 401);
      }),
      browserSessions: true,
    );

    addTearDown(api.dispose);

    await expectLater(api.get('/api/projects'), throwsA(isA<ApiException>()));

    expect(refreshCalls, 1);
    expect(protectedCalls, 1);
    expect(authSession.authenticated, isTrue);
    expect(authSession.token, 'old-access');
    expect(authSession.csrfToken, csrf);
    expect(authSession.generation, generation);

    await api.get('/api/projects');

    expect(refreshCalls, 2);
    expect(protectedCalls, 3);
    expect(authSession.authenticated, isTrue);
    expect(authSession.token, 'new-access');
    expect(authSession.csrfToken, newCsrf);
    expect(authSession.generation, generation);
    expect(authSession.refreshToken, isNull);
  });
}
