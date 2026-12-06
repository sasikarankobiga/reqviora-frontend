part of 'project_management_completion_test.dart';

const _ownerId = '8bcdd3d4-40f9-4f26-8078-f4ab58122111';
const _editorId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _viewerId = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

String _actorToken(String id) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({'sub': id})));
  return 'fixture.$payload.fixture';
}

void _signInProjectOwner() {
  authSession.signIn(_actorToken(_ownerId));
}

void _registerProjectPermissionTests() {
  test('Project draft retains server owner identity', () {
    final draft = ProjectDraft.fromJson({
      'projectId': projectId,
      'version': 1,
      'project': project(),
      'draft': <String, dynamic>{},
    });
    expect(draft.ownerId, _ownerId);
  });

  for (final language in ['en', 'ta']) {
    for (final actor in [_editorId, _viewerId, null]) {
      testWidgets('Non-owner metadata editing is hidden in $language: $actor', (
        tester,
      ) async {
        authSession.signOut();

        if (actor != null) {
          authSession.signIn(_actorToken(actor));
        }

        addTearDown(authSession.signOut);

        final repository = _ProjectsRepository();

        await tester.pumpWidget(
          appFor(
            repository,
            '/projects/$projectId/overview',
            language: language,
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('edit-project')), findsNothing);
        expect(
          find.byKey(const ValueKey('open-project-members')),
          findsOneWidget,
        );
        expect(repository.updatedName, isNull);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
