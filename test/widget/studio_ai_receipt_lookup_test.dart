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
import 'package:reqviora_frontend/features/studio_v7/data/studio_ai_repository.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_job_recovery.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ai_prompt.dart';

const account = '11111111-1111-4111-8111-111111111111';
const project = '22222222-2222-4222-8222-222222222222';
const job = '33333333-3333-4333-8333-333333333333';
const other = '44444444-4444-4444-8444-444444444444';
const submitPath = '/api/ai/jobs/builder-assist';

http.Response _json(Object value, [int status = 200]) =>
    http.Response(jsonEncode(value), status);

void main() {
  test('An account switch invalidates an in-flight receipt response', () async {
    authSession.signIn('first-session');
    addTearDown(authSession.signOut);
    final started = Completer<void>();
    final response = Completer<http.Response>();
    final api = ApiClient(
      MockClient((_) {
        started.complete();
        return response.future;
      }),
    );
    addTearDown(api.dispose);
    final lookup = StudioAiRepository(
      api,
      project,
    ).recoverBuilderReceipt(other);
    final checked = expectLater(
      lookup,
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    await started.future;
    authSession.signOut();
    authSession.signIn('second-session');
    response.complete(_json({'id': job, 'state': 'pending'}));
    await checked;
  });

  for (final clearedElsewhere in [false, true]) {
    testWidgets(
      clearedElsewhere
          ? 'Checking a request cleared by another tab never submits a new job'
          : 'A timed-out submission survives remount and a 404 without a repeat POST',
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
        addTearDown(() => recovery.clear(job));
        final lostResponse = Completer<http.Response>();
        String? submittedKey;
        var submissions = 0;
        var lookups = 0;
        var polls = 0;
        final api = ApiClient(
          MockClient((request) async {
            switch (request.url.path) {
              case '/api/projects/$project':
                return _json({'id': project, 'name': 'Library'});
              case '/api/projects/$project/drafts/current':
                return _json({'draft': {}, 'concurrencyToken': 'revision'});
              case '/api/projects/$project/requirements/candidates':
                return _json([]);
              case submitPath:
                expect(request.method, 'POST');
                submissions++;
                submittedKey = request.headers['Idempotency-Key'];
                expect(recovery.readPendingKey(), submittedKey);
                return lostResponse.future;
              case '$submitPath/receipt':
                expect(request.method, 'GET');
                expect(request.url.queryParameters, {'projectId': project});
                expect(request.headers['Idempotency-Key'], submittedKey);
                lookups++;
                if (lookups == 1) return _json({}, 404);
                return _json({'id': job, 'state': 'completed'});
              case '/api/ai/jobs/$job':
                polls++;
                return _json({
                  'id': job,
                  'projectId': project,
                  'state': 'completed',
                  'referenceId': 'AIJ-000241',
                  'result': jsonEncode({
                    'schemaVersion': '1.0',
                    'audiences': ['Students'],
                    'roles': [],
                    'features': [],
                    'screens': [],
                    'navigation': [],
                    'nextSteps': [],
                  }),
                });
              default:
                throw StateError(
                  'Unexpected request: ${request.method} ${request.url.path}',
                );
            }
          }),
          requestTimeout: const Duration(seconds: 1),
        );
        addTearDown(api.dispose);
        final controller = StudioController(project);
        addTearDown(controller.dispose);
        await controller.load(api);

        Widget view() => ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: StudioAiPrompt(controller: controller),
              ),
            ),
          ),
        );
        await tester.pumpWidget(view());
        await tester.tap(find.byType(CheckboxListTile));
        await tester.pump();
        await tester.tap(find.text('Request AI suggestions'));
        await tester.pump();
        expect(submissions, 1);
        expect(submittedKey, isNotNull);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(lookups, 0);
        expect(recovery.readPendingKey(), submittedKey);
        expect(StudioJobRecovery(other, project, 2).readPendingKey(), isNull);
        expect(StudioJobRecovery(account, other, 1).readPendingKey(), isNull);

        if (clearedElsewhere) {
          expect(recovery.acknowledgePending(submittedKey!, job), isTrue);
          recovery.clear(job);
          await tester.tap(find.text('Check submission'));
          await tester.pumpAndSettle();
          expect(
            find.textContaining('saved request is no longer present'),
            findsOneWidget,
          );
          expect(submissions, 1);
          expect(lookups, 0);
          lostResponse.complete(_json({'id': job, 'state': 'pending'}, 202));
          await tester.pumpWidget(const SizedBox.shrink());
          return;
        }

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(view());
        await tester.pumpAndSettle();
        expect(find.text('Request AI suggestions'), findsNothing);
        await tester.tap(find.text('Check submission'));
        await tester.pumpAndSettle();
        expect(find.textContaining('No receipt yet'), findsOneWidget);
        expect(recovery.readPendingKey(), submittedKey);
        expect(polls, 0);
        await tester.tap(find.text('Check submission'));
        await tester.pumpAndSettle();
        expect(lookups, 2);
        expect(submissions, 1);
        expect(polls, 1);
        expect(recovery.readPendingKey(), isNull);
        expect(recovery.read(), job);
        expect(controller.draft.aiSuggestions.single['title'], 'Students');
        expect(find.textContaining('AIJ-000241'), findsOneWidget);
        lostResponse.complete(_json({'id': job, 'state': 'pending'}, 202));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
