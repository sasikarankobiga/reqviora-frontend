import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  group('Additional API resilience', () {
    for (final status in [410, 413, 422, 504]) {
      test('HTTP $status is preserved without automatic retry', () async {
        var calls = 0;

        final api = ApiClient(
          MockClient((request) async {
            calls++;
            return http.Response('{"code":"request_failed"}', status);
          }),
        );

        addTearDown(api.dispose);

        await expectLater(
          api.get('/api/projects'),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'status',
              status,
            ),
          ),
        );

        expect(calls, 1);
      });
    }

    test('HTTP 503 preserves Retry-After without replay', () async {
      var calls = 0;

      final api = ApiClient(
        MockClient((request) async {
          calls++;

          return http.Response(
            '{"code":"service_unavailable"}',
            503,
            headers: {'Retry-After': '45'},
          );
        }),
      );

      addTearDown(api.dispose);

      await expectLater(
        api.post('/api/ai/jobs', {}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', 503)
              .having(
                (e) => e.retryAfter,
                'retry delay',
                const Duration(seconds: 45),
              ),
        ),
      );

      expect(calls, 1);
    });

    for (final method in ['POST', 'PUT', 'PATCH', 'DELETE']) {
      test('$method timeout does not replay a mutation', () async {
        var calls = 0;
        final pending = Completer<http.Response>();

        final api = ApiClient(
          MockClient((request) {
            calls++;
            expect(request.method, method);
            return pending.future;
          }),
          requestTimeout: const Duration(milliseconds: 30),
        );

        addTearDown(api.dispose);

        final Future<dynamic> operation = switch (method) {
          'POST' => api.post('/api/projects', {}),
          'PUT' => api.put('/api/projects/test', {}),
          'PATCH' => api.patch('/api/projects/test', {}),
          _ => api.delete('/api/projects/test'),
        };

        try {
          await expectLater(
            operation,
            throwsA(
              isA<ApiException>()
                  .having((e) => e.statusCode, 'status', 0)
                  .having((e) => e.message, 'message', contains('timed out')),
            ),
          );

          expect(calls, 1);
        } finally {
          if (!pending.isCompleted) {
            pending.complete(http.Response('{}', 200));
          }
        }

        await Future<void>.delayed(Duration.zero);

        expect(calls, 1);
      });
    }

    test('Provider connection failure does not replay generation', () async {
      var calls = 0;

      final api = ApiClient(
        MockClient((request) async {
          calls++;
          throw http.ClientException('private transport detail');
        }),
      );

      addTearDown(api.dispose);

      await expectLater(
        api.postProvider('/api/ai/generate', {}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', 0)
              .having(
                (e) => e.message,
                'safe message',
                isNot(contains('private transport detail')),
              ),
        ),
      );

      expect(calls, 1);
    });
  });
}
