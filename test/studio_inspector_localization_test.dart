import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_design.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final language in ['en', 'ta']) {
    testWidgets(
      'Inspector localization and accessibility: $language',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1200);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('inspector-localization-account');

        final controller = studioFor(
          'inspector-localization-$language',
        );

        final screen = StudioScreen(
          id: 'screen-1',
          name: 'Home',
          features: ['Save book'],
        )..generated = true;

        screen.elements
          ..clear()
          ..add('Save book');

        screen.properties
          ..clear()
          ..['Save book'] = {
            'kind': 'Button',
            'alignment': 'center',
            'width': 80.0,
            'opacity': 90.0,
            'spacing': 8.0,
          };

        controller.draft.screens
          ..clear()
          ..add(screen);

        controller.draft.selectedScreenId = screen.id;
        controller.draft.rules.clear();

        final before = Map<String, dynamic>.from(
          screen.properties['Save book']!,
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates:
                AppLocalizations.localizationsDelegates,
            supportedLocales:
                AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StudioDesignWorkspace(
                  controller: controller,
                  onContinue: () {},
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(language == 'ta' ? 'அடுக்குகள்' : 'Layers'),
          findsOneWidget,
        );

        final layer = find.descendant(
          of: find.byKey(
            const ValueKey('layer-screen-1-Save book'),
          ),
          matching: find.text('Save book'),
        );

        expect(layer, findsOneWidget);

        await tester.ensureVisible(layer);
        await tester.tap(layer);
        await tester.pumpAndSettle();

        expect(
          find.text(language == 'ta' ? 'பண்புகள்' : 'Properties'),
          findsOneWidget,
        );

        expect(
          find.text(language == 'ta' ? 'சீரமைப்பு' : 'Alignment'),
          findsOneWidget,
        );

        expect(
          find.text(
            language == 'ta' ? 'கூறு வடிவம்' : 'Component style',
          ),
          findsOneWidget,
        );

        final alignment = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(SegmentedButton<String>),
        );

        expect(alignment, findsOneWidget);

        final control =
            tester.widget<SegmentedButton<String>>(alignment);

        expect(control.selected, {'center'});

        expect(
          control.segments.map((segment) => segment.value),
          ['left', 'center', 'right'],
        );

        expect(
          control.segments.map((segment) => segment.tooltip),
          language == 'ta'
              ? [
                  'இடப்புறச் சீரமைப்பு',
                  'மையச் சீரமைப்பு',
                  'வலப்புறச் சீரமைப்பு',
                ]
              : [
                  'Align left',
                  'Align center',
                  'Align right',
                ],
        );

        expect(
          screen.properties['Save book'],
          before,
        );

        expect(tester.takeException(), isNull);
      },
    );
  }
}