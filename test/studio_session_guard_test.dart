import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  test('Account switching creates a fresh Studio controller', () {
    authSession.signIn('test-account-one');

    final first = studioFor('shared-project');
    first.change(() => first.draft.name = 'Account One Draft');

    expect(first.draft.name, 'Account One Draft');
    expect(studioFor('shared-project'), same(first));

    authSession.signOut();
    authSession.signIn('test-account-two');

    final second = studioFor('shared-project');

    expect(second, isNot(same(first)));
    expect(second.draft.name, isNot('Account One Draft'));

    first.change(() => first.draft.name = 'Stale edit');

    expect(first.draft.name, 'Account One Draft');
  });

  test('Previous session controller cannot save', () async {
    authSession.signIn('test-account-one');
    final first = studioFor('shared-project');

    authSession.signOut();
    authSession.signIn('test-account-two');

    var requests = 0;
    final api = ApiClient(
      MockClient((request) async {
        requests++;
        throw StateError('Stale session must not send requests');
      }),
    );
    addTearDown(api.dispose);

    expect(await first.save(api), isFalse);
    expect(requests, 0);
  });

  test('Invalid current draft prevents any save request', () async {
    authSession.signIn('test-account');
    final controller = StudioController('project-1');
    addTearDown(controller.dispose);
    final methods = <String>[];
    final api = ApiClient(
      MockClient((request) async {
        methods.add(request.method);
        return http.Response('{"draft":{}}', 200);
      }),
    );
    addTearDown(api.dispose);

    await controller.load(api);
    expect(await controller.save(api), isFalse);
    expect(methods, ['GET']);
  });

  test('Studio save preserves existing draft fields and token', () async {
    authSession.signIn('test-account');
    final controller = StudioController('project-1');
    addTearDown(controller.dispose);
    final api = ApiClient(
      MockClient((request) async {
        if (request.method == 'PUT') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['expectedConcurrencyToken'], 'current-token');
          expect(body['draft']['guidedBuilder'], {'schemaVersion': '1.0'});
          expect(body['draft']['studioV7']['name'], 'Edited project');
          return http.Response('{"concurrencyToken":"next-token"}', 200);
        }
        if (request.url.path.endsWith('/drafts/current')) {
          return http.Response(
            '{"draft":{"guidedBuilder":{"schemaVersion":"1.0"}},'
            '"concurrencyToken":"current-token"}',
            200,
          );
        }
        return http.Response('{"id":"project-1","name":"Project"}', 200);
      }),
    );
    addTearDown(api.dispose);

    await controller.load(api);
    controller.change(() => controller.draft.name = 'Edited project');
    expect(await controller.save(api), isTrue);
    expect(controller.token, 'next-token');
  });
}
