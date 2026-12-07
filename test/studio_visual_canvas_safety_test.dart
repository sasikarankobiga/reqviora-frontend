import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_visual_canvas.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  testWidgets('Canvas discards keys for removed screens and components', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1200);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    authSession.signIn('canvas-key-test');
    final controller = studioFor('canvas-key-cleanup');
    final screen = StudioScreen(
      id: 'screen-1',
      name: 'Home',
      features: ['Search'],
      elements: ['Search'],
      generated: true,
    );
    controller.draft.screens
      ..clear()
      ..add(screen);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StudioVisualCanvas(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final dynamic state = tester.state(find.byType(StudioVisualCanvas));
    expect(state.elementKeys['screen-1'].containsKey('Search'), isTrue);
    controller.change(() => screen.elements.clear());
    await tester.pumpAndSettle();
    expect(state.elementKeys['screen-1'].containsKey('Search'), isFalse);
    controller.change(() => controller.draft.screens.clear());
    await tester.pumpAndSettle();
    expect(state.elementKeys.containsKey('screen-1'), isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final scenario in [
    'normal',
    'cancelled',
    'stale-revision',
    'approved',
  ]) {
    testWidgets('Visual canvas frame safety: $scenario',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      authSession.signIn('canvas-test-account');

      final controller = studioFor('canvas-safety-$scenario');

      final screen = StudioScreen(
        id: 'screen-1',
        name: 'Home',
        features: ['Search books'],
      )..generated = true;

      controller.draft.screens
        ..clear()
        ..add(screen);

      controller.draft.selectedScreenId = screen.id;
      controller.draft.framePositions.clear();
      controller.draft.approved = scenario == 'approved';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudioVisualCanvas(
                controller: controller,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final frame = find.byKey(
        const ValueKey('canvas-frame-screen-1'),
      );

      expect(frame, findsOneWidget);

      final header = tester.widget<GestureDetector>(frame);

      if (scenario == 'approved') {
        expect(header.onPanStart, isNull);
        expect(header.onPanUpdate, isNull);
        expect(header.onPanEnd, isNull);
      } else {
        expect(header.onPanStart, isNotNull);

        header.onPanStart!(DragStartDetails());

        header.onPanUpdate!(
          DragUpdateDetails(
            globalPosition: const Offset(100, 100),
            delta: const Offset(65, 65),
          ),
        );

        await tester.pumpAndSettle();

        if (scenario == 'cancelled') {
          header.onPanCancel!();
        } else {
          if (scenario == 'stale-revision') {
            controller.change(() {
              controller.draft.name = 'Updated project';
            });
          }

          header.onPanEnd!(DragEndDetails());
        }

        await tester.pumpAndSettle();
      }

      if (scenario == 'normal') {
        final position =
            controller.draft.framePositions[screen.id];

        expect(position, isNotNull);
        expect(position![0], greaterThan(40));
        expect(position[1], greaterThan(40));
      } else {
        expect(
          controller.draft.framePositions.containsKey(screen.id),
          isFalse,
        );
      }

      expect(tester.takeException(), isNull);
    });
  }
}