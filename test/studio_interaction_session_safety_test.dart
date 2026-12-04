import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_interactions_v10.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final staleSession in [false, true]) {
    testWidgets(
      'Interaction rule safety: stale session = $staleSession',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1200);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('interaction-account-one');

        final controller =
            studioFor('interaction-safety-$staleSession');

        final screen = StudioScreen(
          id: 'screen-1',
          name: 'Home',
          features: ['Save book'],
        );

        screen.elements
          ..clear()
          ..add('Save book');

        controller.draft.screens
          ..clear()
          ..add(screen);

        controller.draft.rules.clear();
        controller.draft.selectedScreenId = screen.id;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: StudioInteractionsV10(
                  controller: controller,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final addRule = find.text('Add rule');
        expect(addRule, findsOneWidget);

        await tester.ensureVisible(addRule);
        await tester.tap(addRule);
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
          'Book saved',
        );

        if (staleSession) {
          authSession.signOut();
          authSession.signIn('interaction-account-two');
          await tester.pumpAndSettle();
        }

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Save'),
          ),
        );

        await tester.pumpAndSettle();

        if (staleSession) {
          expect(controller.draft.rules, isEmpty);
        } else {
          expect(controller.draft.rules, hasLength(1));

          final rule = controller.draft.rules.single;

          expect(rule.screenId, screen.id);
          expect(rule.source, 'Save book');
          expect(rule.action, 'Popup');
          expect(rule.message, 'Book saved');
        }

        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Invalid legacy interaction action is normalized on save',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      authSession.signIn('legacy-interaction-account');

      final controller = studioFor('legacy-interaction-test');

      final screen = StudioScreen(
        id: 'screen-1',
        name: 'Home',
        features: ['Save book'],
      );

      screen.elements
        ..clear()
        ..add('Save book');

      final rule = StudioRule(
        screenId: screen.id,
        source: 'Save book',
      )
        ..action = 'UnsupportedLegacyAction'
        ..message = 'Original feedback';

      controller.draft.screens
        ..clear()
        ..add(screen);

      controller.draft.rules
        ..clear()
        ..add(rule);

      controller.draft.selectedScreenId = screen.id;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudioInteractionsV10(
                controller: controller,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final edit = find.byIcon(Icons.edit_outlined);

      expect(edit, findsOneWidget);

      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      expect(rule.action, 'UnsupportedLegacyAction');

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Save'),
        ),
      );

      await tester.pumpAndSettle();

      expect(controller.draft.rules, hasLength(1));
      expect(controller.draft.rules.single.action, 'Popup');
      expect(controller.draft.rules.single.source, 'Save book');
      expect(
        controller.draft.rules.single.message,
        'Original feedback',
      );

      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
