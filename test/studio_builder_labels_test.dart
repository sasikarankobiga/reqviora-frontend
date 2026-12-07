import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_builder_labels.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_stepper_v9.dart';

void main() {
  testWidgets('All builder steps share localized labels and canonical order', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final draft = StudioDraft()..highestStep = 2;

    Future<void> render(Locale locale) async {
      await tester.pumpWidget(
        MaterialApp(
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          locale: locale,
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  StudioStepperV9(projectId: 'locale-test', step: 2, draft: draft),
                  Text(studioStepHeading(context, 2)),
                  Text(studioStepProgress(context, 2)),
                  Text(studioJourneyProgress(context, 2)),
                  Text(studioBuilderLabel(context, 'Save & continue')),
                  Text(studioBuilderLabel(context, 'Continue: features')),
                  Text(studioBuilderLabel(context, 'Choose at least one screen.')),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(const Locale('ta'));
    expect(find.text('8 படி வழிகாட்டி'), findsOneWidget);
    expect(find.text('படி 2 — திரைகள் மற்றும் அம்சங்கள்'), findsOneWidget);
    expect(find.text('படி 2 / 8'), findsOneWidget);
    expect(find.text('25% பயணம்'), findsOneWidget);
    expect(find.text('சேமித்துத் தொடரவும்'), findsOneWidget);
    expect(find.text('தொடரவும்: அம்சங்கள்'), findsOneWidget);
    expect(find.text('குறைந்தது ஒரு திரையைத் தேர்ந்தெடுக்கவும்.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await render(const Locale('en'));
    expect(find.text('8-Step Guided Builder'), findsOneWidget);
    expect(find.text('STEP 2 OF 8'), findsOneWidget);
    expect(find.text('Save & continue'), findsOneWidget);
    expect(find.text('Continue: features'), findsOneWidget);
    expect(draft.highestStep, 2);
    expect(studioSteps.length, 8);
    expect(tester.takeException(), isNull);
  });
}
