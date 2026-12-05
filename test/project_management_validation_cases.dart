part of 'project_management_completion_test.dart';

void _registerProjectValidationTests() {
  for (final language in ['en', 'ta']) {
    testWidgets('Invalid project name is rejected in $language', (
      tester,
    ) async {
      _signInProjectOwner();
      addTearDown(authSession.signOut);
      final repository = _ProjectsRepository();

      await tester.pumpWidget(
        appFor(repository, '/projects/$projectId/overview', language: language),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('edit-project')));
      await tester.pumpAndSettle();

      final name = find.byKey(const ValueKey('edit-project-name'));
      final save = find.byKey(const ValueKey('save-project-edit'));

      await tester.enterText(name, ' ');
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(repository.updatedName, isNull);

      await tester.enterText(name, 'A');
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(repository.updatedName, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Cancelled project edit preserves original data in $language', (
      tester,
    ) async {
      _signInProjectOwner();
      addTearDown(authSession.signOut);
      final repository = _ProjectsRepository();

      await tester.pumpWidget(
        appFor(repository, '/projects/$projectId/overview', language: language),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('edit-project')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('edit-project-name')),
        'Unsaved project name',
      );

      final cancel = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextButton),
      );

      expect(cancel, findsOneWidget);
      await tester.tap(cancel);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(repository.updatedName, isNull);

      await tester.tap(find.byKey(const ValueKey('edit-project')));
      await tester.pumpAndSettle();

      final field = tester.widget<TextFormField>(
        find.byKey(const ValueKey('edit-project-name')),
      );

      expect(field.controller?.text, 'Finance Portal');
      expect(tester.takeException(), isNull);
    });
  }
}

void _registerProjectSessionTests() {
  for (final language in ['en', 'ta']) {
    testWidgets('Stale project edit is rejected in $language', (tester) async {
      _signInProjectOwner();
      addTearDown(authSession.signOut);

      final repository = _ProjectsRepository();

      await tester.pumpWidget(
        appFor(repository, '/projects/$projectId/overview', language: language),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('edit-project')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('edit-project-name')),
        'Stale account edit',
      );

      authSession.signIn('second-account');

      await tester.tap(find.byKey(const ValueKey('save-project-edit')));
      await tester.pumpAndSettle();

      expect(repository.updatedName, isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

class _ReferenceProjectsRepository extends _ProjectsRepository {
  @override
  Future<List<ProjectSummary>> list() async => [
    ProjectSummary.fromJson({...project(), 'referenceId': 'PRJ-000001'}),
  ];
}

void _registerProjectReferenceTests() {
  for (final language in ['en', 'ta']) {
    testWidgets('Project reference and date are localized in $language', (
      tester,
    ) async {
      final repository = _ReferenceProjectsRepository();
      final item = (await repository.list()).single;
      expect(item.referenceId, 'PRJ-000001');

      await tester.pumpWidget(
        appFor(repository, '/projects', language: language),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          language == 'ta'
              ? 'திட்டக் குறிப்பு: PRJ-000001'
              : 'Project reference: PRJ-000001',
        ),
        findsOneWidget,
      );

      expect(
        find.textContaining(
          language == 'ta' ? 'புதுப்பிக்கப்பட்டது ' : 'Updated ',
        ),
        findsOneWidget,
      );

      final search = find.byKey(const ValueKey('project-search'));

      final field = tester.widget<TextField>(search);

      expect(
        field.decoration?.labelText,
        language == 'ta' ? 'திட்டங்களைத் தேடுக' : 'Search projects',
      );

      await tester.enterText(search, 'PRJ-000001');
      await tester.pumpAndSettle();

      expect(find.text('Finance Portal'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
