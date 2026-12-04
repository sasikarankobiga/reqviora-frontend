import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_stepper_v9.dart';

void main() {
  const widths = <double>[320, 375, 768, 1024, 1440];

  for (final width in widths) {
    testWidgets('V11 stepper fits width $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final draft = StudioDraft()..highestStep = 3;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioStepperV9(
              projectId: 'test-project',
              step: 6,
              draft: draft,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(StudioStepperV9), findsOneWidget);
      expect(find.text('8-Step Guided Builder'), width >= 850 ? findsOneWidget : findsNothing);
      expect(find.byType(CircleAvatar), findsNWidgets(8));
      expect(find.byIcon(Icons.check), findsNWidgets(2));
    });
  }

  testWidgets('Opening Step 8 does not imply previous progress', (
    tester,
  ) async {
    final draft = StudioDraft()..highestStep = 1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudioStepperV9(
            projectId: 'test-project',
            step: 8,
            draft: draft,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.text('8'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Current step remains numbered when revisiting it', (
    tester,
  ) async {
    final draft = StudioDraft()..highestStep = 5;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudioStepperV9(
            projectId: 'test-project',
            step: 2,
            draft: draft,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.check), findsNWidgets(3));
    expect(find.text('2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
