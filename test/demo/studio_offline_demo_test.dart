import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';
import 'package:reqviora_frontend/core/demo/demo_storage.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/data/demo_projects_repository.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

void main() {
  test('offline demo can create and reopen projects without HTTP', () async {
    if (!isLocalDemo) return;

    demoRemove('projects');
    final repo = DemoProjectsRepository();
    final starter = await repo.list();
    expect(starter, isNotEmpty);
    expect(starter.first.name, 'School Library Portal');

    final project = await repo.create(
      name: 'Offline demo test',
      description: 'No backend should be called',
      category: 'Productivity',
      designTargets: ['mobile'],
    );
    expect(project.name, 'Offline demo test');
    expect((await repo.list()).any((item) => item.id == project.id), isTrue);

    final client = ApiClient(MockClient((_) async {
      throw StateError('Unexpected network request during local demo');
    }));
    final controller = StudioController(project.id);
    await controller.load(client);
    expect(controller.loaded, isTrue);
    expect(controller.error, isNull);

    controller.change(() {
      controller.draft.audience = 'Students and families';
      controller.draft.idea = 'A browser-only productivity design';
      controller.draft.sourceNames.add('requirements.txt');
      controller.draft.screens.add(StudioScreen(
        id: 'demo-unit-screen', name: 'Home', features: ['Task list'],
      ));
    });
    expect(await controller.save(client), isTrue);

    final reopened = StudioController(project.id);
    await reopened.load(client);
    expect(reopened.draft.audience, 'Students and families');
    expect(reopened.draft.screens.single.name, 'Home');
    expect(reopened.draft.sourceNames, contains('requirements.txt'));

    reopened.snapshot();
    expect(reopened.draft.revisions, isNotEmpty);
    final third = StudioController(project.id);
    await third.load(client);
    expect(third.draft.revisions, isNotEmpty);

    controller.dispose();
    reopened.dispose();
    third.dispose();
    client.dispose();
  });
}
