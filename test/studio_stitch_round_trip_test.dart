import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_export.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

const project = '11111111-1111-4111-8111-111111111111';
const importedId = 'stitch-1234567890abcdef12345678';
const design = {'designRef': 'opaque-reference', 'name': 'Booking'};
const importedScreen = {
  'id': importedId,
  'name': 'Booking',
  'features': <String>[],
  'elements': ['Button'],
  'properties': {
    'Button': {'kind': 'Button', 'label': 'Continue'},
  },
  'generated': true,
};

void main() {
  test('Stitch import, edit, reload and working ZIP preserve the same draft',
      () async {
    authSession.signIn('test-session');
    addTearDown(authSession.signOut);

    final original = StudioDraft()..name = 'Library';
    original.stitchDesigns.add(Map<String, String>.from(design));
    original.screens.add(StudioScreen(
      id: 'existing',
      name: 'Existing screen',
      elements: ['Button'],
      properties: {
        'Button': {'kind': 'Button', 'label': 'Keep my existing edit'},
      },
    ));

    // A JSON round trip prevents the test server from sharing mutable
    // controller maps and accidentally reporting unsaved edits as persisted.
    Map<String, dynamic> copy(Object value) =>
        jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
    var stored = copy({
      'studioV7': original.toJson(),
      'guidedBuilder': {'preserve': true},
    });
    var revision = 0;
    String token() => 'revision-$revision';
    final writes = <String>[];
    http.Response receipt() => http.Response(
      jsonEncode({'draft': stored, 'concurrencyToken': token()}), 200,
    );

    final api = ApiClient(MockClient((request) async {
      final path = request.url.path;
      if (request.method == 'GET') {
        if (path == '/api/projects/$project/drafts/current') return receipt();
        expect(path, '/api/projects/$project');
        return http.Response(jsonEncode({'id': project, 'name': 'Library'}), 200);
      }

      final body = jsonDecode(request.body) as Map;
      expect(body['expectedConcurrencyToken'], token());
      if (request.method == 'PUT') {
        expect(path, '/api/projects/$project/drafts/current');
        stored = copy(body['draft'] as Map);
        writes.add('save');
      } else {
        expect(request.method, 'POST');
        expect(path, '/api/projects/$project/stitch/designs/import');
        expect(body['designRef'], design['designRef']);
        final screens = (stored['studioV7'] as Map)['screens'] as List;
        expect(screens.map((item) => item['id']), ['existing']);
        screens.add(copy(importedScreen));
        writes.add('import');
      }
      revision++;
      return receipt();
    }));
    addTearDown(api.dispose);

    final controller = StudioController(project);
    addTearDown(controller.dispose);
    await controller.load(api);
    expect(controller.canUseServerAi, isTrue);
    expect(await controller.importStitchDesign(
      api, design['designRef']!, importedId,
    ), isTrue);

    final imported = controller.draft.screens.singleWhere(
      (screen) => screen.id == importedId,
    );
    controller.change(() {
      imported.properties['Button']!['label'] = 'Reserve a book';
      imported.properties['Button']!['width'] = 140;
      imported.features.add('Book reservation');
    });
    expect(controller.serverSaved, isFalse);
    final persistedBeforeSave =
        ((stored['studioV7'] as Map)['screens'] as List).last as Map;
    expect(persistedBeforeSave['properties']['Button']['label'], 'Continue');

    expect(await controller.save(api), isTrue);
    expect(writes, ['save', 'import', 'save']);
    expect(controller.token, token());

    final reopened = StudioController(project);
    addTearDown(reopened.dispose);
    await reopened.load(api);
    expect(reopened.serverSaved, isTrue);
    expect(reopened.rawDraft['guidedBuilder'], {'preserve': true});
    expect(reopened.draft.stitchDesigns, [design]);
    expect(reopened.draft.screens.map((screen) => screen.id),
        ['existing', importedId]);
    expect(reopened.draft.screens.first.properties['Button']!['label'],
        'Keep my existing edit');

    final archive = ZipDecoder().decodeBytes(
      buildStudioDraftZip(reopened.draft, project).bytes,
    );
    Map<String, dynamic> readJson(String name) => jsonDecode(
      utf8.decode(archive.files.singleWhere((file) => file.name == name)
          .content as List<int>),
    ) as Map<String, dynamic>;

    final document = readJson('editable-component-properties.json');
    final exported = (document['screens'] as List).singleWhere(
      (screen) => screen['screenId'] == importedId,
    ) as Map;
    expect(exported['properties']['Button']['label'], 'Reserve a book');
    expect(exported['properties']['Button']['width'], 140);
    final projectDocument = readJson('project.json');
    expect(projectDocument['projectId'], project);
    expect(projectDocument['status'], 'working-draft-unapproved');
    final projectScreens = (projectDocument['data'] as Map)['screens'] as List;
    expect((projectScreens.last as Map)['features'], ['Book reservation']);
    final manifest = readJson('manifest.json');
    expect(manifest['status'], 'WORKING_DRAFT_UNAPPROVED');
    for (final entry in manifest['artifacts'] as List) {
      final file = archive.files.singleWhere((file) => file.name == entry['file']);
      final bytes = file.content as List<int>;
      expect(bytes.length, entry['sizeBytes']);
      expect(sha256.convert(bytes).toString(), entry['sha256']);
    }
  });
}
