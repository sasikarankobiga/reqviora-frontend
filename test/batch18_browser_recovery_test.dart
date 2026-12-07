import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final status in [401, 403, 503]) {
    test('Browser CSRF failure $status does not open a session', () async {
      var calls = 0;
      final api = ApiClient(
        MockClient((request) async {
          calls++;
          expect(request.method, 'GET');
          expect(request.url.path, '/api/auth/browser/csrf');
          return http.Response('', status);
        }),
        browserSessions: true,
      );
      addTearDown(api.dispose);

      await api.restoreBrowserSession();

      expect(calls, 1);
      expect(authSession.authenticated, isFalse);
      expect(authSession.token, isNull);
      expect(authSession.refreshToken, isNull);
      expect(authSession.csrfToken, isNull);
    });
  }

  for (final status in [401, 403, 503]) {
    test('Browser refresh failure $status stays signed out', () async {
      final requests = <String>[];
      final csrf = 'a' * 64;

      final api = ApiClient(
        MockClient((request) async {
          requests.add('${request.method} ${request.url.path}');

          if (request.method == 'GET') {
            expect(request.url.path, '/api/auth/browser/csrf');
            return http.Response(jsonEncode({'csrfToken': csrf}), 200);
          }

          expect(request.method, 'POST');
          expect(request.url.path, '/api/auth/browser/refresh');
          expect(request.headers['x-csrf-token'], csrf);

          return http.Response('', status);
        }),
        browserSessions: true,
      );
      addTearDown(api.dispose);

      await api.restoreBrowserSession();

      expect(requests, [
        'GET /api/auth/browser/csrf',
        'POST /api/auth/browser/refresh',
      ]);

      expect(authSession.authenticated, isFalse);
      expect(authSession.token, isNull);
      expect(authSession.refreshToken, isNull);
      expect(authSession.csrfToken, isNull);
    });
  }
}
