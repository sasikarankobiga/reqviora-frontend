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

  testWidgets('Narrow behavior rows use accessible Material menu', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    authSession.signIn('compact-interaction-account');
    final c = StudioController('compact-interactions');
    addTearDown(c.dispose);
    c.draft.screens.add(StudioScreen(
      id: 'home', name: 'Home', features: ['Confirm booking'],
    ));
    c.draft.selectedScreenId = 'home';
    c.draft.rules.add(StudioRule(
      screenId: 'home', source: 'Confirm booking',
      action: 'Popup', message: 'Booking preview',
    ));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: AnimatedBuilder(animation: c, builder: (_, _) =>
            StudioInteractionsV10(controller: c)),
      )),
    ));
    await tester.pumpAndSettle();
    final tile = find.byKey(const ValueKey('studio-behavior-home-Confirm booking'));
    expect(tile, findsOneWidget);
    expect(tester.widget<ListTile>(tile).trailing, isA<PopupMenuButton<String>>());
    final element = tester.element(tile);
    expect(element.findAncestorWidgetOfExactType<Material>(), isNotNull);
    final menu = find.descendant(of: tile, matching: find.byType(PopupMenuButton<String>));
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(c.draft.rules, isEmpty);
    expect(tester.takeException(), isNull);
  });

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
