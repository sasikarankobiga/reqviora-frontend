import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';

void main() {
  setUp(() => authSession.signIn('profile-test-access'));
  tearDown(authSession.signOut);

  for (final status in [403, 413, 422, 503]) {
    test('Profile upload failure $status is not replayed', () async {
      var calls = 0;

      final api = ApiClient(
        MockClient((request) async {
          calls++;

          expect(request.method, 'POST');
          expect(request.url.path, '/api/users/me/profile-image');
          expect(
            request.headers['Authorization'],
            'Bearer profile-test-access',
          );

          return http.Response('', status);
        }),
      );

      addTearDown(api.dispose);

      await expectLater(
        AuthRepository(
          api,
        ).uploadProfileImage('avatar.png', Uint8List.fromList([1, 2, 3])),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            status,
          ),
        ),
      );

      expect(calls, 1);
      expect(authSession.authenticated, isTrue);
    });
  }

  for (final status in [403, 503]) {
    test('Profile deletion failure $status is not replayed', () async {
      var calls = 0;

      final api = ApiClient(
        MockClient((request) async {
          calls++;

          expect(request.method, 'DELETE');
          expect(request.url.path, '/api/users/me/profile-image');
          expect(
            request.headers['Authorization'],
            'Bearer profile-test-access',
          );

          return http.Response('', status);
        }),
      );

      addTearDown(api.dispose);

      await expectLater(
        Future<void>.sync(() => AuthRepository(api).deleteProfileImage()),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            status,
          ),
        ),
      );

      expect(calls, 1);
      expect(authSession.authenticated, isTrue);
    });
  }
}
