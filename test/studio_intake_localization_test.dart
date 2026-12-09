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
import 'package:reqviora_frontend/l10n/app_localizations.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  testWidgets('Intake supports Tamil and English without losing source data',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1200);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    authSession.signIn('test-account');

    const projectId = 'intake-localization-test';

    final draft = StudioDraft()
      ..name = 'Library Project'
      ..idea = 'Help students find books'
      ..typedBrief = 'Help students find books'
      ..voiceTranscript = 'Search the library';

    final api = ApiClient(
      MockClient((request) async {
        if (request.url.path.endsWith('/drafts/current')) {
          return http.Response(
            jsonEncode({
              'draft': {'studioV7': draft.toJson()},
              'concurrencyToken': 'test-token',
            }),
            200,
          );
        }

        if (request.url.path.endsWith('/projects/$projectId')) {
          return http.Response(
            jsonEncode({
              'id': projectId,
              'name': 'Library Project',
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      }),
    );

    addTearDown(api.dispose);

    Future<void> render(Locale locale) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates:
                AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const StudioIntakePage(projectId: projectId),
          ),
        ),
      );

      await tester.pumpAndSettle();
    }

    await render(const Locale('ta'));

    expect(find.text('எழுத்து'), findsOneWidget);
    expect(find.text('குரல்'), findsOneWidget);
    expect(find.text('ஆவணங்கள்'), findsOneWidget);
    expect(find.text('குரல் உரை சேர்க்கப்பட்டது'), findsOneWidget);
    expect(find.text('0 ஆவணங்கள்'), findsOneWidget);

    await tester.tap(find.text('குரல்'));
    await tester.pumpAndSettle();
    final voiceLanguage = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>),
    );
    final languageMenu = find.descendant(
      of: find.byWidget(voiceLanguage),
      matching: find.byWidgetPredicate(
        (widget) => widget is DropdownButton<String>,
      ),
    );
    final items = tester.widget<DropdownButton<String>>(languageMenu).items!;
    expect(items.map((item) => item.value), ['en-US', 'ta-LK']);
    expect(items.map((item) => (item.child as Text).data), ['ஆங்கிலம்', 'தமிழ்']);

    expect(tester.takeException(), isNull);

    await render(const Locale('en'));

    expect(find.text('Type'), findsOneWidget);
    expect(find.text('Voice'), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Transcript added'), findsOneWidget);
    expect(find.text('0 documents'), findsOneWidget);

    final controller = studioFor(projectId);

    expect(controller.draft.typedBrief, 'Help students find books');
    expect(controller.draft.voiceTranscript, 'Search the library');

    controller.change(() {
      controller.draft.sourceNames.add('sample.txt');
      controller.draft.sourceTexts['sample.txt'] = 'Original document';
    });

    await tester.pumpAndSettle();

    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();

    expect(find.text('sample.txt'), findsOneWidget);

    final editButton = find.text('View / edit text');
    await tester.ensureVisible(editButton);
    await tester.tap(editButton);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Stale document edit',
    );

    controller.change(() {
      controller.draft.sourceNames.remove('sample.txt');
      controller.draft.sourceTexts.remove('sample.txt');
      controller.draft.documentIds.remove('sample.txt');
    });

    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Save'),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      controller.draft.sourceNames.contains('sample.txt'),
      isFalse,
    );

    expect(
      controller.draft.sourceTexts.containsKey('sample.txt'),
      isFalse,
    );

    expect(find.byType(AlertDialog), findsNothing);

    expect(tester.takeException(), isNull);
  });
}
