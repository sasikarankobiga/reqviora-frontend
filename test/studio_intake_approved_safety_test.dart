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

  testWidgets('Approved Intake protects typed, voice and document sources', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1200);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    authSession.signIn('intake-approved-account');

    const projectId = 'intake-approved-test';

    final draft =
        StudioDraft()
          ..name = 'Library project'
          ..idea = 'Find library books'
          ..typedBrief = 'Find library books'
          ..voiceTranscript = 'Original transcript'
          ..approved = true;

    const documentId = '11111111-1111-4111-8111-111111111111';

    draft.sourceNames.add('sample.txt');
    draft.documentIds['sample.txt'] = documentId;
    draft.sourceTexts['sample.txt'] = 'Original document';

    var mutationRequests = 0;
    var documentListRequests = 0;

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
              'concurrencyToken': 'approved-test-token',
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

        if (request.url.path.endsWith('/projects/$projectId/documents')) {
          documentListRequests++;

          return http.Response(
            jsonEncode([
              {
                'id': documentId,
                'projectId': projectId,
                'fileName': 'sample.txt',
                'referenceId': 'DOC-000001',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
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

    expect(controller.draft.approved, isTrue);

    final brief = find.byKey(const ValueKey('idea-intake-approved-test'));

    expect(brief, findsOneWidget);
    expect(tester.widget<TextFormField>(brief).enabled, isFalse);

    final prepare = find.widgetWithText(FilledButton, 'Prepare & Continue');

    expect(tester.widget<FilledButton>(prepare).onPressed, isNull);

    await tester.tap(find.text('Voice'));
    await tester.pumpAndSettle();

    final transcript = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Editable transcript',
    );

    expect(transcript, findsOneWidget);
    expect(tester.widget<TextField>(transcript).enabled, isFalse);

    final record = find.widgetWithText(FilledButton, 'Record audio');

    final dictate = find.widgetWithText(OutlinedButton, 'Dictate');

    expect(tester.widget<FilledButton>(record).onPressed, isNull);

    expect(tester.widget<OutlinedButton>(dictate).onPressed, isNull);

    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();

    final upload = find.widgetWithText(OutlinedButton, 'Upload document');

    final edit = find.widgetWithText(TextButton, 'View / edit text');

    expect(tester.widget<OutlinedButton>(upload).onPressed, isNull);

    expect(tester.widget<TextButton>(edit).onPressed, isNull);

    final remove = find.descendant(
      of: find.widgetWithText(ListTile, 'sample.txt'),
      matching: find.byType(IconButton),
    );

    expect(remove, findsOneWidget);
    expect(tester.widget<IconButton>(remove).onPressed, isNull);

    expect(controller.draft.typedBrief, 'Find library books');
    expect(controller.draft.voiceTranscript, 'Original transcript');
    expect(controller.draft.sourceNames, ['sample.txt']);
    expect(controller.draft.sourceTexts['sample.txt'], 'Original document');

    expect(find.text('DOC-000001'), findsOneWidget);
    expect(documentListRequests, 1);
    expect(controller.draft.documentReferences, isEmpty);
    expect(controller.draft.documentIds['sample.txt'], documentId);
    expect(mutationRequests, 0);
    expect(tester.takeException(), isNull);
  });
}
