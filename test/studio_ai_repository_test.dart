import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_ai_repository.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

const project = '11111111-1111-4111-8111-111111111111';
const job = '22222222-2222-4222-8222-222222222222';
const screenId = 'stitch-1234567890abcdef12345678';
const design = {'designRef': 'opaque-reference', 'name': 'Dashboard'};
const screen = {
  'id': screenId,
  'name': 'Dashboard',
  'features': <String>[],
  'elements': ['Button'],
  'properties': {'Button': {'kind': 'Button', 'label': 'Continue'}},
  'generated': true,
};

http.Response response(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  setUp(() => authSession.signIn('test-session'));
  tearDown(authSession.signOut);

  ApiClient api(Future<http.Response> Function(http.Request) handler) {
    final client = ApiClient(MockClient(handler));
    addTearDown(client.dispose);
    return client;
  }

  test('Builder job uses project consent and idempotency key', () async {
    final client = api((request) async {
      expect(request.url.path, '/api/ai/jobs/builder-assist');
      expect(request.headers['Idempotency-Key'], 'unique-key');
      expect(jsonDecode(request.body), {
        'projectId': project,
        'context': 'Project context',
        'consentGranted': true,
      });
      return response({'id': job, 'state': 'pending'}, 202);
    });
    final receipt = await StudioAiRepository(client, project)
        .submitBuilder('Project context', 'unique-key');
    expect(receipt.id, job);
    expect(receipt.terminal, isFalse);
  });

  test('Builder cancellation uses the real project-scoped job response', () async {
    final client = api((request) async {
      expect(request.url.path, '/api/ai/jobs/$job/cancel');
      expect(request.method, 'POST');
      return response({'id': job, 'projectId': project, 'state': 'cancelled'}, 202);
    });
    final status = await StudioAiRepository(client, project).job(job, cancel: true);
    expect(status.terminal, isTrue);
    expect(status.state, 'cancelled');
  });

  test('Rejects a job from another project', () async {
    final client = api((request) async =>
      response({'id': job, 'projectId': job, 'state': 'running'}));
    await expectLater(StudioAiRepository(client, project).job(job),
        throwsFormatException);
  });

  test('Only confirmed server review candidates become context', () async {
    final client = api((request) async {
      expect(request.url.path, '/api/projects/$project/requirements/candidates');
      expect(request.url.queryParameters, {'offset': '0', 'limit': '100'});
      return response([
        {'status': 0, 'title': 'Do not send', 'description': 'Suggested'},
        {'id': 'REQ-TASKS', 'status': 'Confirmed', 'title': 'Show tasks', 'description': 'List',
          'confirmedBy': job, 'confirmedAt': '2026-12-03T00:00:00Z'},
      ]);
    });
    expect(await StudioAiRepository(client, project).confirmedRequirements(),
        ['Show tasks: List']);
  });

  test('Structured suggestions are pending, not automatically applied', () {
    final raw = {
      'schemaVersion': '1.0', 'audiences': ['Students'],
      'roles': ['Reader'], 'features': ['Search'], 'screens': ['Home', 'Results'],
      'navigation': [{'from': 'Home', 'to': 'Results', 'trigger': 'Search'}],
      'nextSteps': ['Review'],
    };
    final suggestions = parseStudioBuilderSuggestions(jsonEncode(raw));
    expect(suggestions, hasLength(7));
    expect(suggestions.every((item) => item['status'] == 'pending'), isTrue);
    raw['navigation'] = [{'from': 'Home', 'to': 'Missing', 'trigger': 'Search'}];
    expect(() => parseStudioBuilderSuggestions(jsonEncode(raw)), throwsFormatException);
  });

  test('Stitch generation, variants, retrieval and safe preview use exact routes', () async {
    final paths = <String>[];
    final client = api((request) async {
      final operation = request.url.pathSegments.last;
      paths.add(operation);
      expect(request.url.path, '/api/projects/$project/stitch/designs/$operation');
      final data = jsonDecode(request.body) as Map;
      if (operation == 'generate' || operation == 'regenerate') {
        expect(data['consentGranted'], isTrue);
        expect(data['deviceType'], 'MOBILE');
        expect(data['prompt'], 'Design a dashboard');
        if (operation == 'regenerate') {
          expect(data['designRef'], 'opaque-reference');
        }
        return response([design]);
      }
      expect(data, {'designRef': 'opaque-reference'});
      return response(operation == 'retrieve' ? design : screen);
    });
    final repo = StudioAiRepository(client, project);
    final generated = await repo.generate('Design a dashboard', 'MOBILE');
    final ref = generated.single.ref;
    await repo.generate('Design a dashboard', 'MOBILE', designRef: ref);
    expect((await repo.retrieve(ref)).name, 'Dashboard');
    expect((await repo.preview(ref)).properties['Button']!['label'], 'Continue');
    expect(paths, ['generate', 'regenerate', 'retrieve', 'import-preview']);
  });

  test('Invalid Stitch references are rejected before provider requests', () async {
    final client = api((request) async {
      fail('Invalid design reference must not reach the provider');
    });
    final repo = StudioAiRepository(client, project);
    for (final invalid in ['', ' ', List.filled(2049, 'x').join()]) {
      await expectLater(repo.retrieve(invalid), throwsArgumentError);
      await expectLater(repo.preview(invalid), throwsArgumentError);
      await expectLater(
        repo.generate('Design', 'MOBILE', designRef: invalid),
        throwsArgumentError,
      );
    }
  });

  test('Rejects duplicate references and invalid provider design names', () async {
    for (final invalid in [
      [design, design],
      [
        {'designRef': 'opaque-reference', 'name': List.filled(121, 'x').join()},
      ],
      [
        {'designRef': 'opaque-reference', 'name': 'Invalid\u0000name'},
      ],
    ]) {
      final client = api((request) async => response(invalid));
      await expectLater(
        StudioAiRepository(client, project).generate('Design', 'MOBILE'),
        throwsFormatException,
      );
    }
  });

  test('Stitch tool failure warns against blind generation retry', () {
    final message = studioAiError(
      const ApiException(502, 'STITCH_TOOL_FAILED (HTTP 502)'),
    );
    expect(message, contains('Check the saved design reference'));
    expect(message, contains('no new result was applied'));
    expect(studioAiError(const ApiException(429, 'quota')),
        contains('rate limit'));
  });

  test('Unavailable Stitch asset preserves reference recovery guidance', () {
    final message = studioAiError(
      const ApiException(502, 'STITCH_ASSET_UNAVAILABLE (HTTP 502)'),
    );
    expect(message, contains('Keep the saved design reference'));
    expect(message, contains('retry its preview'));
    expect(message, contains('No editable screen was imported'));
  });

  test('Provider quota errors are not represented as successful results', () async {
    final client = api((request) async => response({'code': 'STITCH_HTTP_429'}, 429));
    await expectLater(
      StudioAiRepository(client, project).generate('Design', 'MOBILE'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 429)),
    );
  });

  test('Stale account repository cannot initiate provider request', () async {
    final client = api((request) async => throw StateError('Unexpected request'));
    final repo = StudioAiRepository(client, project);
    authSession.signIn('other-session');
    await expectLater(repo.generate('Design', 'MOBILE'), throwsA(isA<ApiException>()));
  });

  test('Stitch import saves existing edits first and adopts server token', () async {
    final controller = StudioController(project);
    addTearDown(controller.dispose);
    final draft = StudioDraft()..name = 'Original';
    Map<String, dynamic>? saved;
    final client = api((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/drafts/current')) {
        return response({
          'draft': {'guidedBuilder': {'preserve': true}, 'studioV7': draft.toJson()},
          'concurrencyToken': 'initial',
        });
      }
      if (request.method == 'GET') return response({'id': project, 'name': 'Original'});
      if (request.method == 'PUT') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['expectedConcurrencyToken'], 'initial');
        saved = Map<String, dynamic>.from(body['draft'] as Map);
        expect(saved!['studioV7']['name'], 'Edited');
        return response({'concurrencyToken': 'saved'});
      }
      expect(request.url.path, '/api/projects/$project/stitch/designs/import');
      expect(jsonDecode(request.body), {
        'designRef': 'opaque-reference', 'expectedConcurrencyToken': 'saved',
      });
      final studio = Map<String, dynamic>.from(saved!['studioV7'] as Map);
      studio['screens'] = [screen];
      return response({
        'draft': {...saved!, 'studioV7': studio},
        'concurrencyToken': 'imported',
      });
    });
    await controller.load(client);
    controller.change(() => controller.draft.name = 'Edited');
    expect(await controller.importStitchDesign(client, 'opaque-reference', screenId), isTrue);
    expect(controller.draft.name, 'Edited');
    expect(controller.draft.screens.single.id, screenId);
    expect(controller.rawDraft['guidedBuilder'], {'preserve': true});
    expect(controller.token, 'imported');
    expect(controller.serverSaved, isTrue);
  });

  test('Design references survive old and current draft serialization', () {
    final draft = StudioDraft();
    draft.stitchDesigns.add(Map<String, String>.from(design));
    expect(StudioDraft.fromJson(draft.toJson()).stitchDesigns, [design]);
    expect(StudioDraft.fromJson({}).stitchDesigns, isEmpty);
  });
}
