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

  testWidgets('OCR cancellation releases processing lock', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1200);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    authSession.signIn('ocr-test-account');

    const projectId = 'ocr-consent-test';
    const documentId = '11111111-1111-4111-8111-111111111111';

    final draft =
        StudioDraft()
          ..name = 'Library project'
          ..idea = 'Find library books'
          ..typedBrief = 'Find library books';

    draft.sourceNames.add('sample.pdf');
    draft.documentIds['sample.pdf'] = documentId;

    var mutationRequests = 0;

    final api = ApiClient(
      MockClient((request) async {
        if (request.method != 'GET') {
          mutationRequests++;
          return http.Response('{}', 403);
        }

        if (request.url.path.endsWith('/drafts/current')) {
          return http.Response(
            jsonEncode({
              'draft': {'studioV7': draft.toJson()},
              'concurrencyToken': 'ocr-test-token',
            }),
            200,
          );
        }

        if (request.url.path.endsWith('/projects/$projectId')) {
          return http.Response(
            jsonEncode({'id': projectId, 'name': 'Library project'}),
            200,
          );
        }

        return http.Response('{}', 404);
      }),
    );

    addTearDown(api.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: StudioIntakePage(projectId: projectId)),
      ),
    );

    await tester.pumpAndSettle();

    final controller = studioFor(projectId);
    final before = jsonEncode(controller.draft.toJson());

    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();

    final ocr = find.widgetWithText(TextButton, 'Use external OCR: sample.pdf');

    expect(ocr, findsOneWidget);

    await tester.ensureVisible(ocr);
    await tester.tap(ocr);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Use external OCR?'), findsOneWidget);

    final upload = find.widgetWithText(OutlinedButton, 'Upload document');

    expect(tester.widget<OutlinedButton>(upload).onPressed, isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Use external OCR?'), findsNothing);

    expect(tester.widget<OutlinedButton>(upload).onPressed, isNotNull);

    expect(mutationRequests, 0);
    expect(jsonEncode(controller.draft.toJson()), before);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
