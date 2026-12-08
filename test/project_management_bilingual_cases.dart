part of 'project_management_completion_test.dart';

void _registerBilingualDashboardTests() {
  for (final language in ['en', 'ta']) {
    for (final width in <double>[320, 375, 430, 768, 1024, 1440, 1920]) {
      testWidgets('Bilingual dashboard $language at ${width.toInt()}px', (
        tester,
      ) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.binding.setSurfaceSize(Size(width, 900));

        await tester.pumpWidget(
          appFor(_ProjectsRepository(), '/projects', language: language),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            language == 'ta'
                ? 'புதிய திட்டத்தை உருவாக்கு'
                : 'Create New Project',
          ),
          findsOneWidget,
        );

        expect(find.byKey(const ValueKey('project-search')), findsOneWidget);

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Localized project overview in $language', (tester) async {
      _signInProjectOwner();
      addTearDown(authSession.signOut);
      await tester.pumpWidget(
        appFor(
          _ProjectsRepository(),
          '/projects/$projectId/overview',
          language: language,
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text(
          language == 'ta'
              ? 'முன்னேற்றம் வடிவமைப்பியில் கண்காணிக்கப்படுகிறது.'
              : 'Progress is tracked in the Builder.',
        ),
        findsOneWidget,
      );

      expect(find.text('DRAFT · EDITABLE'), findsNothing);
      expect(find.text('வரைவு · திருத்தக்கூடியது'), findsNothing);

      expect(
        find.text(language == 'ta' ? 'பதிப்பு 1' : 'Version 1'),
        findsOneWidget,
      );

      for (var i = 1; i <= 8; i++) {
        expect(
          find.text(language == 'ta' ? 'படி $i' : 'Step $i'),
          findsWidgets,
        );
      }

      final indicators = tester.widgetList<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );

      expect(indicators.any((indicator) => indicator.value == .125), isFalse);

      expect(find.byKey(const ValueKey('edit-project')), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  }
}
