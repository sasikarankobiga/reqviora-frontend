import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_design.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final approved in [false, true]) {
    testWidgets(
      'Layer protection: approved = $approved',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1200);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('component-test-account');

        final controller = studioFor(
          'component-protection-$approved',
        );

        final screen = StudioScreen(
          id: 'screen-1',
          name: 'Home',
          features: ['Search books', 'Save book'],
        );

        screen.properties.clear();
        screen.elements.clear();
        screen.elements.addAll([
          'Search books',
          'Save book',
        ]);

        screen.properties['Search books'] = {
          'kind': 'Search',
          'locked': true,
        };

        screen.properties['Save book'] = {
          'kind': 'Button',
          'locked': false,
        };

        screen.generated = true;

        controller.draft.screens
          ..clear()
          ..add(screen);

        controller.draft.selectedScreenId = screen.id;
        controller.draft.approved = approved;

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

        ReorderableDragStartListener layerHandle(String name) {
          final finder = find.descendant(
            of: find.byKey(ValueKey('layer-screen-1-$name')),
            matching: find.byType(ReorderableDragStartListener),
          );

          expect(finder, findsOneWidget);
          return tester.widget<ReorderableDragStartListener>(finder);
        }

        expect(layerHandle('Search books').enabled, isFalse);
        expect(layerHandle('Save book').enabled, !approved);

        final addButtons = tester
            .widgetList<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton &&
                    widget.tooltip == 'Add component',
              ),
            )
            .toList();

        expect(addButtons, isNotEmpty);

        for (final button in addButtons) {
          expect(button.onPressed == null, approved);
        }

        final layerButtons = tester.widgetList<IconButton>(
          find.byWidgetPredicate(
            (widget) =>
                widget is IconButton &&
                ['Hide', 'Show', 'Lock', 'Unlock']
                    .contains(widget.tooltip),
          ),
        );

        expect(layerButtons, isNotEmpty);

        for (final button in layerButtons) {
          expect(button.onPressed == null, approved);
        }

        expect(
          screen.elements,
          ['Search books', 'Save book'],
        );

        expect(
          screen.properties['Search books']?['locked'],
          isTrue,
        );

        expect(tester.takeException(), isNull);
      },
    );
  }
}