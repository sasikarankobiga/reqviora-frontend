import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_theme_panel.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';

void main() {
  testWidgets('Theme localization preserves canonical design settings',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1200);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = studioFor('theme-localization-test');
    final draft = controller.draft;

    draft.fontWeight = 'Bold';
    draft.textAlign = 'Center';
    draft.gradientEnabled = true;
    draft.gradientAngle = 90;

    final originalPrimary = draft.primaryColor;
    final originalPalette = draft.palette;

    Future<void> render(Locale locale) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates:
            AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: StudioThemePanel(controller: controller),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await render(const Locale('ta'));

    expect(find.text('திட்டத் தோற்றம் மட்டும்'), findsOneWidget);
    expect(find.text('எழுத்தமைப்பு'), findsOneWidget);
    expect(find.text('திசை: 90°'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await render(const Locale('en'));

    expect(find.text('Project theme only'), findsOneWidget);
    expect(find.text('Typography'), findsOneWidget);
    expect(find.text('Direction: 90°'), findsOneWidget);

    expect(draft.fontWeight, 'Bold');
    expect(draft.textAlign, 'Center');
    expect(draft.gradientEnabled, isTrue);
    expect(draft.gradientAngle, 90);
    expect(draft.primaryColor, originalPrimary);
    expect(draft.palette, originalPalette);

    expect(tester.takeException(), isNull);
  });
}