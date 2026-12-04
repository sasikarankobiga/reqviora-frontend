import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_identity.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'Identity labels switch between Tamil and English without changing draft values',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = studioFor('identity-localization-test');
      final draft = controller.draft;

      draft.name = 'Library Project';
      draft.targets
        ..clear()
        ..add('Web');
      draft.target = 'Web';
      draft.webStack = 'Default (recommended)';

      Future<void> render(Locale locale) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates:
                AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StudioIdentityPanel(
                  controller: controller,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render(const Locale('ta'));

      expect(find.text('இணையம்'), findsOneWidget);
      expect(find.text('கையடக்க சாதனம்'), findsOneWidget);
      expect(find.text('கணினி'), findsOneWidget);
      expect(find.text('தளம்: Web'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await render(const Locale('en'));

      expect(find.text('Mobile'), findsOneWidget);
      expect(find.text('Desktop'), findsOneWidget);
      expect(find.text('Platform: Web'), findsOneWidget);

      expect(controller.draft.name, 'Library Project');
      expect(controller.draft.targets, ['Web']);
      expect(controller.draft.target, 'Web');
      expect(controller.draft.webStack, 'Default (recommended)');
      expect(tester.takeException(), isNull);
    },
  );
}