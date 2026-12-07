import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_design.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'normal',
    'cancel',
    'invalid-action',
    'missing-target',
    'stale-session',
    'locked-layer',
  ]) {
    testWidgets('Navigation functional safety: $scenario', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      authSession.signIn('navigation-functional-account');

      final controller = studioFor('navigation-functional-$scenario');
      final draft = controller.draft;

      final screen = StudioScreen(
        id: 'screen-1',
        name: 'Home',
        features: ['Open books'],
      );

      screen.elements
        ..clear()
        ..add('Open books');

      screen.properties
        ..clear()
        ..['Open books'] = {
          'kind': 'Button',
          'locked': scenario == 'locked-layer',
        };

      screen.generated = true;

      final destination = StudioScreen(
        id: 'screen-2',
        name: 'Library',
        features: ['Read books'],
      )..generated = true;

      draft.screens
        ..clear()
        ..addAll([screen, destination]);

      draft.selectedScreenId = screen.id;

      final rule = StudioRule(
        screenId: screen.id,
        source: 'Open books',
      )
        ..action = scenario == 'invalid-action'
            ? 'UnsupportedLegacyAction'
            : 'Navigate'
        ..target = scenario == 'missing-target'
            ? 'removed-screen'
            : destination.id
        ..message = 'Open library';

      draft.rules
        ..clear()
        ..add(rule);

      final initialAction = rule.action;
      final initialTarget = rule.target;

      await tester.pumpWidget(
        MaterialApp(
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

      final layer = find.descendant(
        of: find.byKey(
          const ValueKey('layer-screen-1-Open books'),
        ),
        matching: find.text('Open books'),
      );

      expect(layer, findsOneWidget);

      await tester.ensureVisible(layer);
      await tester.tap(layer);
      await tester.pumpAndSettle();

      final routeButton = find.widgetWithText(
        OutlinedButton,
        'Tap action / route',
      );

      expect(routeButton, findsOneWidget);

      if (scenario == 'locked-layer') {
        expect(
          tester.widget<OutlinedButton>(routeButton).onPressed,
          isNull,
        );

        expect(rule.action, initialAction);
        expect(rule.target, initialTarget);
        expect(tester.takeException(), isNull);
        return;
      }

      await tester.ensureVisible(routeButton);
      await tester.pumpAndSettle();
      await tester.tap(routeButton);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(rule.action, initialAction);
      expect(rule.target, initialTarget);

      if (scenario == 'stale-session') {
        authSession.signOut();
        authSession.signIn('another-navigation-account');
      }

      if (scenario == 'missing-target') {
        final save = find.widgetWithText(
          FilledButton,
          'Save interaction',
        );

        expect(
          tester.widget<FilledButton>(save).onPressed,
          isNull,
        );

        final dropdown = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(DropdownButtonFormField<String>),
        ).last;

        await tester.tap(dropdown);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Library').last);
        await tester.pumpAndSettle();

        expect(
          tester.widget<FilledButton>(save).onPressed,
          isNotNull,
        );
      }

      if (scenario == 'cancel') {
        await tester.tap(
          find.widgetWithText(TextButton, 'Cancel'),
        );
      } else {
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            'Save interaction',
          ),
        );
      }

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(draft.rules, hasLength(1));
      expect(rule.source, 'Open books');
      expect(rule.message, 'Open library');

      if (scenario == 'invalid-action') {
        expect(rule.action, 'No action');
      } else {
        expect(rule.action, initialAction);
      }

      if (scenario == 'missing-target') {
        expect(rule.target, destination.id);
      } else {
        expect(rule.target, initialTarget);
      }

      expect(tester.takeException(), isNull);
    });
  }
}