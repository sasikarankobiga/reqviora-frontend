import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_stitch_validation.dart';

const id = 'stitch-1234567890abcdef12345678';

Map<String, dynamic> validScreen() => {
  'id': id,
  'name': 'Library',
  'generated': true,
  'features': ['Search books'],
  'elements': ['Button'],
  'properties': {
    'Button': {'kind': 'Button', 'label': 'Continue', 'width': 120},
  },
};

void main() {
  test('Valid editable design preserves component properties', () {
    final screen = validateImportedStitchScreen(validScreen(), id);

    expect(screen.id, id);
    expect(screen.features, ['Search books']);
    expect(screen.properties['Button']?['label'], 'Continue');
    expect(screen.properties['Button']?['width'], 120);
    expect(screen.generated, isTrue);

    screen.properties['Button']!['label'] = 'Next';
    expect(screen.toJson()['properties']['Button']['label'], 'Next');
  });

  final invalidCases = <String, Map<String, dynamic>>{
    'incorrect screen identity': {'id': 'wrong-id'},
    'empty screen name': {'name': ' '},
    'unconfirmed generation': {'generated': false},
    'duplicate components': {
      'elements': ['Button', 'Button'],
    },
    'empty components': {'elements': <String>[]},
    'invalid feature type': {
      'features': [12],
    },
    'invalid properties': {'properties': 'invalid'},
    'missing component property': {'properties': <String, dynamic>{}},
    'unsupported component': {
      'properties': {
        'Button': {'kind': 'Unsupported', 'label': 'Continue'},
      },
    },
    'invalid component label': {
      'properties': {
        'Button': {'kind': 'Button', 'label': 123},
      },
    },
    'unexpected property reference': {
      'properties': {
        'Button': {'kind': 'Button', 'label': 'Continue'},
        'Unknown': {'kind': 'Card', 'label': 'Unknown'},
      },
    },
  };

  for (final entry in invalidCases.entries) {
    test('Rejects ${entry.key}', () {
      final raw = validScreen()..addAll(entry.value);

      expect(
        () => validateImportedStitchScreen(raw, id),
        throwsFormatException,
      );
    });
  }
}
