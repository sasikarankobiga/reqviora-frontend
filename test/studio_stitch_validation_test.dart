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

  test('Accepts backend text limits and empty optional labels', () {
    final raw = validScreen()
      ..['name'] = List.filled(120, 'a').join()
      ..['features'] = <String>[]
      ..['properties'] = {
        'Button': {'kind': 'Button', 'label': ''},
      };
    final screen = validateImportedStitchScreen(raw, id);
    expect(screen.name.length, 120);
    expect(screen.features, isEmpty);
    expect(screen.properties['Button']?['label'], '');
  });

  final invalidCases = <String, Map<String, dynamic>>{
    'incorrect screen identity': {'id': 'wrong-id'},
    'empty screen name': {'name': ' '},
    'oversized screen name': {'name': List.filled(121, 'a').join()},
    'control character in screen name': {'name': 'Title\u0000'},
    'unconfirmed generation': {'generated': false},
    'duplicate components': {
      'elements': ['Button', 'Button'],
    },
    'component names with control characters': {
      'elements': ['Button\u0000'],
      'properties': {
        'Button\u0000': {'kind': 'Button', 'label': 'Continue'},
      },
    },
    'oversized component name': {
      'elements': [List.filled(121, 'a').join()],
      'properties': {
        List.filled(121, 'a').join(): {'kind': 'Button', 'label': 'Continue'},
      },
    },
    'ambiguous component names': {
      'elements': ['Button', ' button '],
      'properties': {
        'Button': {'kind': 'Button', 'label': 'Continue'},
        ' button ': {'kind': 'Button', 'label': 'Next'},
      },
    },
    'oversized feature name': {
      'features': [List.filled(201, 'a').join()],
    },
    'feature with control characters': {
      'features': ['Search\u0000'],
    },
    'oversized feature list': {
      'features': List.generate(101, (index) => 'Feature $index'),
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
    'oversized component label': {
      'properties': {
        'Button': {'kind': 'Button', 'label': List.filled(161, 'a').join()},
      },
    },
    'control character in component label': {
      'properties': {
        'Button': {'kind': 'Button', 'label': 'Continue\u0000'},
      },
    },
    'non-string component property key': {
      'properties': {
        'Button': {'kind': 'Button', 'label': 'Continue', 1: 'invalid'},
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
