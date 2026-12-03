import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_blueprint_repository.dart';

void main() {
  test('Maps an explicit feature link with the current draft token', () async {
    final api = ApiClient(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/projects/p1/blueprints/map-studio');
        expect(jsonDecode(request.body), {
          'expectedConcurrencyToken': 'draft-token',
          'links': [
            {
              'screenId': 'home',
              'feature': 'Tasks',
              'requirementIds': ['REQ-TASKS'],
            },
          ],
        });
        return http.Response(
          jsonEncode({
            'version': 5,
            'concurrencyToken': 'new-token',
            'draft': {'studioV7': {}},
          }),
          200,
        );
      }),
    );
    addTearDown(api.dispose);
    await StudioBlueprintRepository(api).mapToBlueprint('p1', 'draft-token', [
      (screenId: 'home', feature: 'Tasks', requirementId: 'REQ-TASKS'),
    ]);
  });

  test(
    'Reads a persisted projection and its mapping issues without writing',
    () async {
      final api = ApiClient(
        MockClient((request) async {
          expect(request.method, 'GET');
          expect(
            request.url.path,
            '/api/projects/p1/blueprints/studio-preview',
          );
          return http.Response(
            jsonEncode({
              'draftVersion': 4,
              'projection': {
                'mappingVersion': 'studio-blueprint-v1',
                'blueprint': {'projectId': 'p1', 'screens': []},
                'issues': [
                  {'message': 'Add a requirement link'},
                ],
              },
            }),
            200,
          );
        }),
      );
      addTearDown(api.dispose);
      final projection = await StudioBlueprintRepository(
        api,
      ).projectDraft('p1');
      expect(projection.draftVersion, 4);
      expect(projection.issues, ['Add a requirement link']);
    },
  );

  test('Rejects a projection for another project', () async {
    final api = ApiClient(
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'draftVersion': 4,
            'projection': {
              'mappingVersion': 'studio-blueprint-v1',
              'blueprint': {'projectId': 'another-project'},
              'issues': [],
            },
          }),
          200,
        ),
      ),
    );
    addTearDown(api.dispose);
    await expectLater(
      StudioBlueprintRepository(api).projectDraft('p1'),
      throwsFormatException,
    );
  });
}
