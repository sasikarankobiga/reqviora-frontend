import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_blueprint_mapping_validation.dart';

Map<String, dynamic> link({
  String screen = 'screen-1',
  String feature = 'Search',
  List<String> ids = const ['REQ-001'],
}) => {'screenId': screen, 'feature': feature, 'requirementIds': ids};

void main() {
  test('Accepts valid explicit feature mappings', () {
    expect(
      () => validateStudioBlueprintLinks([link(), link(feature: 'Filter')]),
      returnsNormally,
    );
  });

  test('Accepts the same feature on different screens', () {
    expect(
      () => validateStudioBlueprintLinks([link(), link(screen: 'screen-2')]),
      returnsNormally,
    );
  });

  test('Rejects empty mappings', () {
    expect(() => validateStudioBlueprintLinks([]), throwsArgumentError);
  });

  test('Rejects more than 500 mappings', () {
    expect(
      () => validateStudioBlueprintLinks(
        List.generate(501, (i) => link(feature: 'Feature $i')),
      ),
      throwsArgumentError,
    );
  });

  test('Rejects duplicate feature mappings', () {
    expect(
      () => validateStudioBlueprintLinks([link(), link()]),
      throwsArgumentError,
    );
  });

  test('Rejects empty screen and feature references', () {
    for (final value in [link(screen: ''), link(feature: ' ')]) {
      expect(() => validateStudioBlueprintLinks([value]), throwsArgumentError);
    }
  });

  test('Rejects missing and duplicate requirements', () {
    for (final ids in <List<String>>[
      [],
      ['REQ-001', 'REQ-001'],
      [' '],
      [List.filled(101, 'x').join()],
    ]) {
      expect(
        () => validateStudioBlueprintLinks([link(ids: ids)]),
        throwsArgumentError,
      );
    }
  });

  test('Accepts exactly 50 distinct requirements', () {
    final ids = List.generate(50, (i) => 'REQ-$i');

    expect(
      () => validateStudioBlueprintLinks([
        link(ids: ids),
        link(feature: 'Filter', ids: ids),
      ]),
      returnsNormally,
    );
  });

  test('Rejects more than 50 requirements across mappings', () {
    expect(
      () => validateStudioBlueprintLinks([
        link(ids: List.generate(50, (i) => 'REQ-$i')),
        link(feature: 'Filter', ids: ['REQ-51']),
      ]),
      throwsArgumentError,
    );
  });
}
