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
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_builder.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  const widths = <double>[320, 375, 390, 768, 1024, 1200, 1440, 1920];
  final cases = [
    for (final language in ['en', 'ta'])
      for (final width in widths)
        for (var step = 1; step <= studioSteps.length; step++)
          (language, width, step),
  ];

  for (final (language, width, step) in cases) {
    testWidgets('V11 Builder step $step at width $width ($language)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      authSession.signIn('test-account');

      final projectId = 'responsive-$language-$step-$width';

      final draft =
          StudioDraft()
            ..name = 'Library Project'
            ..idea = 'Help students find books'
            ..audience = 'Students'
            ..highestStep = step
            ..logoPreset = '';

      draft.screens.add(
        StudioScreen(id: 'screen-1', name: 'Home', features: ['Search books']),
      );

      draft.selectedScreenId = 'screen-1';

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
              jsonEncode({'id': projectId, 'name': 'Library Project'}),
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
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StudioBuilderPage(projectId: projectId, step: step),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final controller = studioFor(projectId);

      expect(controller.loaded, isTrue);
      expect(controller.error, isNull);

      expect(
        language == 'ta'
            ? find.textContaining('படி $step — ')
            : find.text('Step $step — ${studioSteps[step - 1]}'),
        findsOneWidget,
      );

      if (width == 320 && step == 4) {
        final checks =
            language == 'ta'
                ? {
                  'திட்டப் பெயர் சேர்க்கப்பட்டது': 'முடிந்தது',
                  'பிராண்ட் அடையாளம் தேர்ந்தெடுக்கப்பட்டது': 'முடிவடையவில்லை',
                }
                : {
                  'Project name added': 'Complete',
                  'Brand identity selected': 'Incomplete',
                };
        for (final entry in checks.entries) {
          await tester.ensureVisible(find.text(entry.key));
          await tester.pumpAndSettle();
          final node = tester.getSemantics(find.bySemanticsLabel(entry.key));
          expect(node.getSemanticsData().value, entry.value);
        }
      }
    });
  }
}
