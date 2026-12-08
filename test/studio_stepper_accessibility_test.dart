import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_builder_labels.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_stepper_v9.dart';

void main() {
  for (final width in [320.0, 768.0]) {
    for (final language in ['en', 'ta']) {
      testWidgets('Active Builder step stays visible at $width ($language)',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 900);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final semantics = tester.ensureSemantics();
        final draft = StudioDraft()..highestStep = 8;

        Widget app(int step) => MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: StudioStepperV9(
                projectId: 'responsive-fixture',
                step: step,
                draft: draft,
              ),
            ),
          ),
        );

        void verify(int step) {
          final finder = find.byKey(ValueKey('studio-step-$step'));
          expect(finder, findsOneWidget);
          final viewport = tester.getRect(find.byType(SingleChildScrollView));
          expect(viewport.contains(tester.getCenter(finder)), isTrue);
          final context = tester.element(finder);
          expect(
            find.bySemanticsLabel('$step. ${studioStepLabel(context, step)}'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }

        try {
          await tester.pumpWidget(app(8));
          await tester.pumpAndSettle();
          verify(8);
          await tester.pumpWidget(app(1));
          await tester.pumpAndSettle();
          verify(1);
        } finally {
          semantics.dispose();
        }
      });
    }
  }
}
