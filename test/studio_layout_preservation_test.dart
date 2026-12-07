import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_models.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_layout_seed.dart';

void main() {
  StudioScreen customScreen() => StudioScreen(
    id: 'screen-1',
    name: 'Library',
    features: ['Find books', 'Save book'],
    elements: ['Custom card', 'Find books'],
    properties: {
      'Custom card': {'kind': 'Card', 'width': 90},
      'Find books': {'kind': 'Search', 'width': 80},
    },
  );

  test('Customized layout keeps component order and properties', () {
    final screen = customScreen();

    seedStudioLayout(screen, preserveExisting: true);

    expect(screen.elements, ['Custom card', 'Find books', 'Save book']);

    expect(screen.properties['Custom card'], {'kind': 'Card', 'width': 90});

    expect(screen.properties['Find books'], {'kind': 'Search', 'width': 80});

    expect(screen.properties['Save book']?['kind'], 'Button');
    expect(screen.generated, isTrue);
  });

  test('Repeated layout generation does not duplicate layers', () {
    final screen = customScreen();

    seedStudioLayout(screen, preserveExisting: true);
    seedStudioLayout(screen, preserveExisting: true);

    expect(screen.elements.length, 3);
    expect(screen.properties.length, 3);
  });

  test('Removed feature layer is not restored', () {
    final screen = customScreen();

    screen.features.remove('Find books');
    screen.elements.remove('Find books');
    screen.properties.remove('Find books');

    seedStudioLayout(screen, preserveExisting: true);

    expect(screen.elements, ['Custom card', 'Save book']);
    expect(screen.properties.containsKey('Find books'), isFalse);
  });

  test('Default generation retains feature-based behavior', () {
    final screen = customScreen();

    seedStudioLayout(screen);

    expect(screen.elements, ['Find books', 'Save book']);
    expect(screen.properties.containsKey('Custom card'), isFalse);
    expect(screen.properties['Find books']?['width'], 80);
  });

  test('Empty initial layout receives a header fallback', () {
    final screen = StudioScreen(
      id: 'empty-screen',
      name: 'Empty',
      features: [],
      elements: [],
    );

    seedStudioLayout(screen);

    expect(screen.elements, ['Header']);
    expect(screen.properties['Header']?['kind'], 'Header');
    expect(screen.generated, isTrue);
  });
}
