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
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_review.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final staleSession in [false, true]) {
    testWidgets(
      'Invitation safety: stale session = $staleSession',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1200);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('test-account-one');

        final projectId = 'invitation-test-$staleSession';
        final controller = studioFor(projectId);

        final requests = <Map<String, dynamic>>[];

        final api = ApiClient(
          MockClient((request) async {
            if (request.method == 'POST' &&
                request.url.path.endsWith('/invitations')) {
              expect(
                request.url.path,
                '/api/projects/$projectId/invitations',
              );

              requests.add(
                jsonDecode(request.body) as Map<String, dynamic>,
              );

              return http.Response('{}', 201);
            }

            return http.Response('{}', 404);
          }),
        );

        addTearDown(api.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(api)],
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: StudioReviewPage(
                    projectId: projectId,
                    controller: controller,
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final exportSection = find.text('6. Export & share');

        expect(exportSection, findsOneWidget);

        await tester.ensureVisible(exportSection);
        await tester.pumpAndSettle();

        await tester.tap(exportSection);
        await tester.pumpAndSettle();

        final share = find.text('Share project');

        await tester.ensureVisible(share);
        await tester.tap(share);
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
          'collaborator@example.com',
        );

        if (staleSession) {
          authSession.signOut();
          authSession.signIn('test-account-two');
          await tester.pumpAndSettle();
        }

        await tester.tap(find.text('Send invitation'));
        await tester.pumpAndSettle();

        if (staleSession) {
          expect(requests, isEmpty);

          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
        } else {
          expect(requests, hasLength(1));
          expect(
            requests.single['recipientEmail'],
            'collaborator@example.com',
          );
          expect(requests.single['role'], 'Viewer');
        }

        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}