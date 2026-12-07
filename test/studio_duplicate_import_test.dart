import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

const project = '11111111-1111-4111-8111-111111111111';
const screenId = 'stitch-1234567890abcdef12345678';

void main() {
  test('Duplicate import preserves the edited existing screen', () async {
    authSession.signIn('test-session');
    addTearDown(authSession.signOut);

    final draft = StudioDraft()..name = 'Library';

    draft.screens.add(
      StudioScreen(
        id: screenId,
        name: 'Existing edited screen',
        elements: ['Button'],
        features: ['Search books'],
        generated: true,
        properties: {
          'Button': {'kind': 'Button', 'label': 'My custom label'},
        },
      ),
    );

    var writes = 0;

    final api = ApiClient(
      MockClient((request) async {
        if (request.method != 'GET') {
          writes++;
          return http.Response('{}', 409);
        }

        final payload =
            request.url.path.endsWith('/drafts/current')
                ? {
                  'draft': {'studioV7': draft.toJson()},
                  'concurrencyToken': 'revision',
                }
                : {'id': project, 'name': 'Library'};

        return http.Response(jsonEncode(payload), 200);
      }),
    );

    addTearDown(api.dispose);

    final controller = StudioController(project);
    addTearDown(controller.dispose);

    await controller.load(api);

    expect(controller.canUseServerAi, isTrue);
    expect(controller.draft.screens.length, 1);

    final before = jsonEncode(controller.draft.toJson());
    final revision = controller.localRevision;

    final result = await controller.importStitchDesign(
      api,
      'opaque-reference',
      screenId,
    );

    expect(result, isFalse);
    expect(writes, 0);
    expect(controller.localRevision, revision);
    expect(jsonEncode(controller.draft.toJson()), before);
    expect(controller.error, contains('already imported'));
    expect(
      controller.draft.screens.single.properties['Button']?['label'],
      'My custom label',
    );
  });
}
