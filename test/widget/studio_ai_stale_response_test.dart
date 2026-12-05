import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ai_prompt.dart';

const account = '11111111-1111-4111-8111-111111111111';
const project = '22222222-2222-4222-8222-222222222222';
const job = '33333333-3333-4333-8333-333333333333';

void main() {
  testWidgets(
    'Changed draft retains receipt without applying stale AI result',
    (tester) async {
      authSession.startBrowserSession(
        account,
        'test-session',
        DateTime.utc(2030),
        'test-csrf',
      );

      addTearDown(authSession.signOut);

      final recovery = StudioJobRecovery(
        account,
        project,
        authSession.generation,
      );

      recovery.remember(job);
      addTearDown(() => recovery.clear(job));

      final response = Completer<http.Response>();
      var polls = 0;
      var writes = 0;

      final api = ApiClient(
        MockClient((request) async {
          if (request.method != 'GET') {
            writes++;
            return http.Response('{}', 403);
          }

          if (request.url.path == '/api/ai/jobs/$job') {
            polls++;
            return response.future;
          }

          if (request.url.path.endsWith('/drafts/current')) {
            return http.Response(
              jsonEncode({'draft': {}, 'concurrencyToken': 'revision'}),
              200,
            );
          }

          return http.Response(
            jsonEncode({'id': project, 'name': 'Library'}),
            200,
          );
        }),
      );

      addTearDown(api.dispose);

      final controller = StudioController(project);
      addTearDown(controller.dispose);

      await controller.load(api);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: StudioAiPrompt(controller: controller),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Resume job'));
      await tester.pump();

      expect(polls, 1);

      controller.change(() {
        controller.draft.name = 'Updated project';
      });

      response.complete(
        http.Response(
          jsonEncode({
            'id': job,
            'projectId': project,
            'state': 'completed',
            'result': jsonEncode({
              'schemaVersion': '1.0',
              'audiences': ['Students'],
              'roles': [],
              'features': [],
              'screens': [],
              'navigation': [],
              'nextSteps': [],
            }),
          }),
          200,
        ),
      );

      await tester.pumpAndSettle();

      expect(controller.draft.name, 'Updated project');
      expect(controller.draft.aiSuggestions, isEmpty);
      expect(recovery.read(), job);
      expect(writes, 0);
      expect(find.text('Resume job'), findsOneWidget);
      expect(find.textContaining('Draft changed while AI'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Resume job'));
      await tester.pumpAndSettle();

      expect(polls, 2);
      expect(controller.draft.aiSuggestions.single['title'], 'Students');
      expect(controller.draft.aiSuggestions.single['status'], 'pending');
      expect(recovery.read(), job);
      expect(writes, 0);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
