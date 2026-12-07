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
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_intake.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'save-failure',
    'stale-session',
    'another-dialog',
  ]) {
    testWidgets(
      'Intake preparation lifecycle: $scenario',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1200);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('preparation-test-account');

        final projectId = 'preparation-$scenario';

        final draft = StudioDraft()
          ..name = 'Library project'
          ..idea = 'Help students find books'
          ..typedBrief = 'Help students find books';

        final response = Completer<http.Response>();
        var saveRequests = 0;

        final api = ApiClient(
          MockClient((request) async {
            if (request.url.path.endsWith('/drafts/current')) {
              if (request.method == 'PUT') {
                saveRequests++;
                return response.future;
              }

              return http.Response(
                jsonEncode({
                  'draft': {'studioV7': draft.toJson()},
                  'concurrencyToken': 'preparation-token',
                }),
                200,
              );
            }

            if (request.url.path.endsWith('/projects/$projectId')) {
              return http.Response(
                jsonEncode({
                  'id': projectId,
                  'name': 'Library project',
                }),
                200,
              );
            }

            return http.Response('{}', 404);
          }),
        );

        addTearDown(api.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              apiClientProvider.overrideWithValue(api),
            ],
            child: MaterialApp(
              home: StudioIntakePage(projectId: projectId),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final prepare = find.widgetWithText(
          FilledButton,
          'Prepare & Continue',
        );

        await tester.ensureVisible(prepare);
        await tester.tap(prepare);

        for (var i = 0; i < 30 && saveRequests == 0; i++) {
          await tester.pump(
            const Duration(milliseconds: 100),
          );
        }

        expect(saveRequests, 1);
        expect(find.byType(AlertDialog), findsOneWidget);

        if (scenario == 'another-dialog') {
          final dialogContext = tester.element(
            find.byType(AlertDialog),
          );

          unawaited(
            showDialog<void>(
              context: dialogContext,
              builder: (context) => AlertDialog(
                title: const Text('Independent dialog'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close independent dialog'),
                  ),
                ],
              ),
            ),
          );

          await tester.pump(
            const Duration(milliseconds: 400),
          );

          expect(find.text('Independent dialog'), findsOneWidget);
        }

        if (scenario == 'stale-session') {
          authSession.signOut();
          authSession.signIn('another-preparation-account');

          response.complete(
            http.Response(
              jsonEncode({
                'concurrencyToken': 'new-token',
              }),
              200,
            ),
          );
        } else {
          response.complete(
            http.Response('{}', 403),
          );
        }

        if (scenario == 'stale-session') {
          for (var i = 0; i < 20; i++) {
            await tester.pump(
              const Duration(milliseconds: 100),
            );
          }

          expect(find.byType(AlertDialog), findsNothing);
        } else {
          await tester.pumpAndSettle();
        }

        if (scenario == 'another-dialog') {
          expect(
            find.text('Independent dialog'),
            findsOneWidget,
          );

          await tester.tap(
            find.text('Close independent dialog'),
          );

          await tester.pumpAndSettle();
        }

        expect(find.byType(AlertDialog), findsNothing);

        if (scenario == 'stale-session') {
          expect(
            find.text('Unable to save project. Please retry.'),
            findsNothing,
          );
        } else {
          expect(
            find.text('Unable to save project. Please retry.'),
            findsOneWidget,
          );

          expect(
            tester.widget<FilledButton>(prepare).onPressed,
            isNotNull,
          );
        }

        expect(
          find.byType(StudioIntakePage),
          findsOneWidget,
        );

        expect(saveRequests, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}