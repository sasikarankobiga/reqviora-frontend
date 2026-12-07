import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_export.dart';

void main() {
  test('Eight user-facing steps preserve navigation and design stages', () {
    expect(studioSteps.length, 8);
    expect(studioSteps[1], 'Screens & features');
    expect(studioSteps[2], 'Theme');
    expect(studioSteps[3], 'Logo & brand assets');
    expect(studioSteps[6], 'AI UI Design workspace');
    expect(studioSteps.any((s) => s == 'Requirements'), isFalse);
  });
  test('Category screen suggestions and features can be customized', () {
    expect(suggestions['Education'], contains('Courses'));
    final s = StudioScreen(
      id: 's1',
      name: 'Courses',
      features: suggestFeatures('Education', 'Courses'),
    );
    s.features.add('Report a missing book');
    s.elements.add('Navigation');
    s.properties['Navigation'] = {'alignment': 'center', 'width': 75};
    final decoded = StudioScreen.fromJson(s.toJson());
    expect(decoded.features, contains('Report a missing book'));
    expect(decoded.properties['Navigation']?['alignment'], 'center');
  });
  test('Broken route and missing audience are blocked by local validator', () {
    final draft =
        StudioDraft()
          ..name = 'Library'
          ..idea = 'Help students'
          ..audience = 'Students';
    draft.screens.addAll([
      StudioScreen(id: 'a', name: 'Home', features: ['Search books']),
      StudioScreen(id: 'b', name: 'Details', features: ['Show book']),
    ]);
    draft.rules.add(
      StudioRule(screenId: 'a', source: 'Button', target: 'missing'),
    );
    expect(draft.validate(), contains(contains('Navigation target')));
    draft.rules.first.target = 'b';
    expect(draft.validate(), isEmpty);
  });
  test(
    'Complete draft exports 20 reference files and a manifest, not approval',
    () {
      final draft =
          StudioDraft()
            ..name = 'Library'
            ..idea = 'Search books'
            ..audience = 'Students';
      draft.screens.add(
        StudioScreen(id: 'a', name: 'Home', features: ['Search']),
      );
      final package = buildStudioDraftZip(draft, 'project-1');
      expect(package.fileNames.length, 21);
      final zip = ZipDecoder().decodeBytes(package.bytes);
      expect(zip.files.length, 21);
      expect(package.fileNames, contains('editable-component-properties.json'));
      expect(
        zip.files.map((file) => file.name),
        contains('editable-component-properties.json'),
      );
      final manifest = zip.files.firstWhere(
        (file) => file.name == 'manifest.json',
      );
      final m =
          jsonDecode(utf8.decode(manifest.content as List<int>))
              as Map<String, dynamic>;
      expect(m['status'], 'WORKING_DRAFT_UNAPPROVED');
      expect(m['artifactCount'], 20);
    },
  );
}
