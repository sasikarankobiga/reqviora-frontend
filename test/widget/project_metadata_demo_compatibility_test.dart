import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';
import 'package:reqviora_frontend/core/frontend_identity/frontend_identity.dart';
import 'package:reqviora_frontend/features/projects/data/demo_projects_repository.dart';
import 'package:reqviora_frontend/features/projects/presentation/project_metadata_access.dart';

void main() {
  test('Local demo editing does not bypass production ownership', () async {
    frontendIdentity.signOut();
    addTearDown(frontendIdentity.signOut);

    final email =
        'metadata-demo-${DateTime.now().microsecondsSinceEpoch}@example.invalid';
    const password = 'DemoFixture123!';

    expect(frontendIdentity.register('Demo Account', email, password), isNull);

    expect(
      frontendIdentity.verify(email, frontendIdentity.pendingCode!),
      isTrue,
    );

    expect(frontendIdentity.signIn(email, password), isNull);

    final repository = DemoProjectsRepository();

    final project = await repository.create(
      name: 'Local project',
      description: 'Demo fixture',
      category: 'Software',
      designTargets: const ['web'],
    );

    final draft = await repository.draft(project.id);

    expect(draft.ownerId, isNull);
    expect(canEditProjectMetadata(draft), isLocalDemo);

    frontendIdentity.signOut();

    expect(authSession.authenticated, isFalse);
    expect(canEditProjectMetadata(draft), isFalse);
  });
}
