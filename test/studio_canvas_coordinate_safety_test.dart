import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_visual_canvas.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'missing-coordinate',
    'non-finite',
    'negative-coordinate',
    'actual-drag',
    'approved-drag',
  ]) {
    testWidgets(
      'Canvas coordinate and gesture safety: $scenario',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1200);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('canvas-coordinate-account');

        final controller = studioFor(
          'canvas-coordinate-$scenario',
        );

        final draft = controller.draft;

        final screen = StudioScreen(
          id: 'screen-1',
          name: 'Home',
          features: ['Search books'],
        )..generated = true;

        draft.screens
          ..clear()
          ..add(screen);

        draft.rules.clear();
        draft.framePositions.clear();
        draft.selectedScreenId = screen.id;
        draft.approved = scenario == 'approved-drag';

        if (scenario == 'missing-coordinate') {
          draft.framePositions[screen.id] = [40.0];
        }

        if (scenario == 'non-finite') {
          draft.framePositions[screen.id] = [
            double.infinity,
            40.0,
          ];
        }

        if (scenario == 'negative-coordinate') {
          draft.framePositions[screen.id] = [
            -100.0,
            -200.0,
          ];
        }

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
        expect(tester.takeException(), isNull);

        final rect = tester.getRect(frame);

        expect(rect.left.isFinite, isTrue);
        expect(rect.top.isFinite, isTrue);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.top, greaterThanOrEqualTo(0));

        if (scenario == 'actual-drag' ||
            scenario == 'approved-drag') {
          await tester.drag(
            frame,
            const Offset(120, 80),
          );

          await tester.pumpAndSettle();

          if (scenario == 'actual-drag') {
            final position = draft.framePositions[screen.id];

            expect(position, isNotNull);
            expect(position![0], greaterThan(40));
            expect(position[1], greaterThan(40));
          } else {
            expect(
              draft.framePositions.containsKey(screen.id),
              isFalse,
            );
          }
        }

        if (scenario == 'missing-coordinate') {
          expect(draft.framePositions[screen.id], [40.0]);
        }

        if (scenario == 'non-finite') {
          expect(
            draft.framePositions[screen.id]!.first.isInfinite,
            isTrue,
          );
        }

        if (scenario == 'negative-coordinate') {
          expect(
            draft.framePositions[screen.id],
            [-100.0, -200.0],
          );
        }

        expect(tester.takeException(), isNull);
      },
    );
  }
}