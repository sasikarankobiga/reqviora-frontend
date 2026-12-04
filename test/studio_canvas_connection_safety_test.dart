import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_visual_canvas.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'normal',
    'stale-revision',
    'stale-session',
    'cancelled',
    'locked',
  ]) {
    testWidgets(
      'Canvas connection safety: $scenario',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1200);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('canvas-connection-account');

        final controller = studioFor(
          'canvas-connection-$scenario',
        );

        final draft = controller.draft;

        final source = StudioScreen(
          id: 'screen-1',
          name: 'Home',
          features: ['Open library'],
        )..generated = true;

        source.elements
          ..clear()
          ..add('Open library');

        source.properties
          ..clear()
          ..['Open library'] = {
            'kind': 'Button',
            'locked': scenario == 'locked',
          };

        final target = StudioScreen(
          id: 'screen-2',
          name: 'Library',
          features: ['Read books'],
        )..generated = true;

        draft.screens
          ..clear()
          ..addAll([source, target]);

        draft.rules.clear();
        draft.framePositions.clear();
        draft.selectedScreenId = source.id;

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

        final preview = find.byWidgetPredicate(
          (widget) =>
              widget is PreviewPhone &&
              widget.screen?.id == source.id,
        );

        expect(preview, findsOneWidget);

        final phone = tester.widget<PreviewPhone>(preview);

        phone.onElementTap!('Open library');

        await tester.pumpAndSettle();

        final cancel = find.text(
          'Choose destination for Open library · Cancel',
        );

        if (scenario == 'locked') {
          expect(cancel, findsNothing);
        } else {
          expect(cancel, findsOneWidget);
        }

        if (scenario == 'stale-revision') {
          controller.change(() {
            draft.name = 'Updated project';
          });
        }

        if (scenario == 'stale-session') {
          authSession.signOut();
          authSession.signIn('another-canvas-account');
        }

        if (scenario == 'cancelled') {
          await tester.tap(cancel);
          await tester.pumpAndSettle();
        }

        final destination = find.byKey(
          const ValueKey('canvas-frame-screen-2'),
        );

        expect(destination, findsOneWidget);

        final header = tester.widget<GestureDetector>(
          destination,
        );

        header.onTap!();

        await tester.pumpAndSettle();

        if (scenario == 'normal') {
          expect(draft.rules, hasLength(1));

          final rule = draft.rules.single;

          expect(rule.screenId, source.id);
          expect(rule.source, 'Open library');
          expect(rule.target, target.id);
          expect(rule.action, 'Navigate');
        } else {
          expect(draft.rules, isEmpty);
        }

        expect(tester.takeException(), isNull);
      },
    );
  }
}