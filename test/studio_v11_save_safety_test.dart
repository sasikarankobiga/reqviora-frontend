import 'dart:async';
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

  test('Concurrent edits survive an in-flight save', () async {
    authSession.signIn('test-account');

    final c = StudioController('project-1');
    addTearDown(c.dispose);

    final started = Completer<void>();
    final response = Completer<http.Response>();

    var puts = 0;

    final api = ApiClient(
      MockClient((request) async {
        if (request.method == 'PUT') {
          puts++;

          final body = jsonDecode(request.body);
          expect(body['draft']['studioV7']['name'], 'First edit');

          started.complete();
          return response.future;
        }

        if (request.url.path.endsWith('/drafts/current')) {
          return http.Response(
            '{"draft":{},"concurrencyToken":"current-token"}',
            200,
          );
        }

        return http.Response('{"id":"project-1","name":"Project"}', 200);
      }),
    );

    addTearDown(api.dispose);

    await c.load(api);

    c.change(() {
      c.draft.name = 'First edit';
      c.draft.highestStep = 2;
    });

    final pending = c.save(api, advanceToStep: 3);

    await started.future;

    c.change(() => c.draft.name = 'Second edit');

    expect(await c.save(api), isFalse);

    response.complete(http.Response('{"concurrencyToken":"next-token"}', 200));

    expect(await pending, isFalse);
    expect(c.draft.name, 'Second edit');
    expect(c.serverSaved, isFalse);
    expect(c.token, 'next-token');
    expect(c.draft.highestStep, 3);
    expect(puts, 1);
  });

  test('Approved draft blocks editing, undo, redo and save', () async {
    authSession.signIn('test-account');

    final c = StudioController('project-2');
    addTearDown(c.dispose);

    c.change(() => c.draft.name = 'First version');
    c.change(() => c.draft.name = 'Second version');

    c.draft.approved = true;

    final before = jsonEncode(c.draft.toJson());
    final revision = c.localRevision;

    var requests = 0;

    final api = ApiClient(
      MockClient((request) async {
        requests++;
        return http.Response('{}', 500);
      }),
    );

    addTearDown(api.dispose);

    c.change(() => c.draft.name = 'Unauthorized edit');
    c.undo();
    c.redo();

    expect(await c.save(api), isFalse);
    expect(jsonEncode(c.draft.toJson()), before);
    expect(c.localRevision, revision);
    expect(requests, 0);
  });
}
