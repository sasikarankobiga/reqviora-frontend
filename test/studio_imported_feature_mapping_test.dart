import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_stitch_validation.dart';

const screenId = 'stitch-1234567890abcdef12345678';

Map<String, dynamic> screen(List<String> features) => {
  'id': screenId,
  'name': 'Library',
  'generated': true,
  'features': features,
  'elements': ['Button'],
  'properties': {
    'Button': {'kind': 'Button', 'label': 'Find books', 'width': 120},
  },
};

void main() {
  test('Preserves distinct imported features and editable properties', () {
    final result = validateImportedStitchScreen(
      screen(['Search books', 'Borrow books']),
      screenId,
    );

    expect(result.features, ['Search books', 'Borrow books']);
    expect(result.properties['Button']?['label'], 'Find books');
    expect(result.properties['Button']?['width'], 120);
  });

  test('Rejects empty imported feature names', () {
    expect(
      () => validateImportedStitchScreen(screen([' ']), screenId),
      throwsFormatException,
    );
  });

  test('Rejects duplicate imported features', () {
    expect(
      () => validateImportedStitchScreen(
        screen(['Search books', 'Search books']),
        screenId,
      ),
      throwsFormatException,
    );
  });

  test('Rejects case and whitespace equivalent features', () {
    expect(
      () => validateImportedStitchScreen(
        screen(['Search books', ' SEARCH BOOKS ']),
        screenId,
      ),
      throwsFormatException,
    );
  });

  test('Does not invent features when provider supplies none', () {
    final result = validateImportedStitchScreen(screen([]), screenId);

    expect(result.features, isEmpty);
  });
}
