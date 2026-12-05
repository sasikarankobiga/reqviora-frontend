import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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

const _account = '11111111-1111-4111-8111-111111111111';
const _project = '22222222-2222-4222-8222-222222222222';
const _job = '33333333-3333-4333-8333-333333333333';

void main() {
  test(
    'job receipts are account and project scoped and conditionally cleared',
    () {
      final first = StudioJobRecovery(_account, _project, 1);
      final reopened = StudioJobRecovery(_account, _project, 2);
      first.remember(_job);
      addTearDown(() => reopened.clear(_job));
      expect(reopened.read(), _job);
      expect(StudioJobRecovery(_job, _project, 2).read(), isNull);
      expect(StudioJobRecovery(_account, _job, 2).read(), isNull);
      reopened.clear(_project);
      expect(first.read(), _job);
      first.remember('not a job ID');
      expect(first.read(), _job);
    },
  );

  for (final cancel in [false, true]) {
    for (final tamil in [false, true]) {
    testWidgets(
      '${cancel ? 'reopened Studio clears the receipt after server-confirmed cancellation' : 'reopened Studio resumes a receipt and clears it after explicit save'} (${tamil ? 'ta' : 'en'})',
      (tester) async {
        authSession.startBrowserSession(
          _account,
          'test-session',
          DateTime.utc(2030),
          'test-csrf',
        );
        addTearDown(authSession.signOut);
        final store = StudioJobRecovery(
          _account,
          _project,
          authSession.generation,
        );
        store.remember(_job);
        addTearDown(() => store.clear(_job));
        final reads = <String>[];
        final writes = <String>[];
        final api = ApiClient(
          MockClient((request) async {
            final path = request.url.path;
            Object payload;
            if (request.method == 'POST') {
              expect(path, '/api/ai/jobs/$_job/cancel');
              writes.add(path);
              payload = {
                'id': _job,
                'projectId': _project,
                'state': 'cancelled',
              };
            } else if (request.method == 'PUT') {
              writes.add(path);
              payload = {'concurrencyToken': 'new-revision'};
            } else {
              expect(request.method, 'GET');
              reads.add(path);
              payload = switch (path) {
                '/api/projects/$_project' => {
                  'id': _project,
                  'name': 'Library',
                },
                '/api/projects/$_project/drafts/current' => {
                  'draft': {},
                  'concurrencyToken': 'revision',
                },
                '/api/ai/jobs/$_job' => {
                  'id': _job,
                  'projectId': _project,
                  'state': 'completed',
                  'result': jsonEncode({
                    'schemaVersion': '1.0',
                    'audiences': ['Library visitors'],
                    'roles': [],
                    'features': [],
                    'screens': [],
                    'navigation': [],
                    'nextSteps': [],
                  }),
                },
                _ => throw StateError('Unexpected GET $path'),
              };
            }
            return http.Response(jsonEncode(payload), 200);
          }),
        );
        addTearDown(api.dispose);
        final controller = StudioController(_project);
        addTearDown(controller.dispose);
        await controller.load(api);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(api)],
            child: MaterialApp(
              locale: Locale(tamil ? 'ta' : 'en'),
              supportedLocales: const [Locale('en'), Locale('ta')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: StudioAiPrompt(controller: controller),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (cancel) {
          await tester.tap(find.text(tamil ? 'பணியை ரத்து செய்' : 'Cancel job'));
          await tester.pumpAndSettle();
          expect(writes, ['/api/ai/jobs/$_job/cancel']);
          expect(find.text(tamil ? 'பணி ரத்து செய்யப்பட்டது.' : 'Job cancelled.'), findsOneWidget);
          expect(store.read(), isNull);
          return;
        }
        await tester.tap(find.text(tamil ? 'பணியைத் தொடரவும்' : 'Resume job'));
        await tester.pumpAndSettle();
        expect(reads.where((path) => path.startsWith('/api/ai/')), [
          '/api/ai/jobs/$_job',
        ]);
        expect(writes, isEmpty);
        expect(controller.draft.aiSuggestions.single['status'], 'pending');
        expect(store.read(), _job);
        final save = find.text(tamil ? 'மதிப்பாய்வு செய்த பரிந்துரைகளைச் சேமி' : 'Save reviewed suggestions');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(writes, ['/api/projects/$_project/drafts/current']);
        expect(store.read(), isNull);
      },
    );
    }
  }
}
