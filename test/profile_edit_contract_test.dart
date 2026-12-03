import 'dart:convert';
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

  test('display name update sends authenticated PATCH with trimmed name', () async {
    final api = ApiClient(MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/users/me/profile');
      expect(request.headers['Authorization'], 'Bearer profile-test-access');
      expect(jsonDecode(request.body), {'displayName': 'New Name'});
      return http.Response('{"displayName":"New Name"}', 200);
    }));
    addTearDown(api.dispose);
    expect(await AuthRepository(api).updateProfile(' New Name '),
        {'displayName': 'New Name'});
  });

  test('profile image upload uses the protected multipart contract', () async {
    final api = ApiClient(MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/users/me/profile-image');
      expect(request.headers['Authorization'], 'Bearer profile-test-access');
      expect(request.headers['content-type'], contains('multipart/form-data'));
      expect(request.body, contains('name="file"'));
      expect(request.body, contains('filename="avatar.png"'));
      expect(request.body, contains('image/png'));
      return http.Response('{"avatarUrl":"https://example.test/avatar"}', 200);
    }));
    addTearDown(api.dispose);
    final result = await AuthRepository(api).uploadProfileImage(
      'original.png', Uint8List.fromList([1, 2, 3]),
    );
    expect(result['avatarUrl'], 'https://example.test/avatar');
  });

  test('private image is downloaded and deleted using bearer authorization', () async {
    final methods = <String>[];
    final api = ApiClient(MockClient((request) async {
      expect(request.url.path, '/api/users/me/profile-image');
      expect(request.headers['Authorization'], 'Bearer profile-test-access');
      methods.add(request.method);
      return request.method == 'GET'
          ? http.Response.bytes([1, 2, 3], 200)
          : http.Response('', 204);
    }));
    addTearDown(api.dispose);
    final repository = AuthRepository(api);
    expect(await repository.getProfileImage(), [1, 2, 3]);
    await repository.deleteProfileImage();
    expect(methods, ['GET', 'DELETE']);
  });

  test('invalid image and display name are rejected before network access', () async {
    final api = ApiClient(MockClient((_) async {
      fail('Invalid profile changes must not reach the server');
    }));
    addTearDown(api.dispose);
    final repository = AuthRepository(api);
    await expectLater(repository.updateProfile(' '), throwsArgumentError);
    await expectLater(repository.uploadProfileImage('a.svg', Uint8List(1)),
        throwsArgumentError);
    await expectLater(repository.uploadProfileImage('a.png', Uint8List(0)),
        throwsArgumentError);
    await expectLater(repository.uploadProfileImage('a.png', Uint8List(2 * 1024 * 1024 + 1)),
        throwsArgumentError);
  });

  test('signed-out profile mutations are rejected', () async {
    authSession.signOut();
    final api = ApiClient(MockClient((_) async {
      fail('Signed-out account must not send profile changes');
    }));
    addTearDown(api.dispose);
    final repository = AuthRepository(api);
    await expectLater(repository.updateProfile('New Name'), throwsA(isA<ApiException>()));
    expect(() => repository.deleteProfileImage(), throwsA(isA<ApiException>()));
    expect(() => repository.uploadProfileImage('a.png', Uint8List(1)), throwsA(isA<ApiException>()));
  });
}
