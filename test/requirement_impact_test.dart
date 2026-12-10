import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/second_brain/domain/requirement_impact.dart';

void main() {
  Map<String, dynamic> graph() => {
    'requirements': [
      {'id': 'R1', 'status': 'confirmed', 'text': 'Book appointment'},
      {'id': 'R2', 'status': 'confirmed', 'text': 'Unmapped'},
      {'id': 'R3', 'status': 'suggested', 'text': 'Unapproved'},
    ],
    'features': [{'id': 'F1', 'requirementIds': ['R1']}],
    'screens': [
      {'id': 'S1', 'featureIds': ['F1'], 'componentIds': ['C1', 'C2']},
      {'id': 'S2', 'featureIds': [], 'componentIds': ['C2']},
    ],
    'components': [
      {'id': 'C1', 'screenId': 'S1', 'actionIds': ['A1', 'A2']},
      {'id': 'C2', 'screenId': 'S2', 'actionIds': ['A2']},
    ],
    'actions': [
      {'id': 'A1', 'componentId': 'C1', 'navigationId': 'N1'},
      {'id': 'A2', 'componentId': 'C2'},
    ],
    'navigation': [
      {'id': 'N1', 'sourceScreenId': 'S1', 'targetScreenId': 'S2', 'actionId': 'A1'},
    ],
  };

  test('Derives indirect action and direct destination impact only', () {
    final index = RequirementImpactIndex.fromSnapshot(
      jsonEncode({'blueprint': graph()}),
    )!;
    final impact = index.forRequirement('R1')!;
    expect(impact.featureIds, ['F1']);
    expect(impact.screenIds, ['S1']);
    expect(impact.componentIds, ['C1']);
    expect(impact.actionIds, ['A1']);
    expect(impact.routeIds, ['N1']);
    expect(impact.destinationIds, ['S2']);
    expect(index.forRequirement('R2')!.actionIds, isEmpty);
    expect(index.forRequirement('R3'), isNull);
    expect(() => impact.actionIds.add('A3'), throwsUnsupportedError);
  });

  test('Rejects duplicate identity and missing snapshot graph', () {
    final malformed = graph();
    malformed['actions'] = [{'id': 'A1'}, {'id': 'A1'}];
    expect(RequirementImpactIndex.fromSnapshot(jsonEncode({'blueprint': malformed})), isNull);
    expect(RequirementImpactIndex.fromSnapshot('{}'), isNull);
  });

  test('Does not infer a route with a mismatched source or owner', () {
    final malformed = graph();
    malformed['navigation'] = [
      {'id': 'N1', 'sourceScreenId': 'S2', 'targetScreenId': 'S1', 'actionId': 'A1'},
    ];
    final impact = RequirementImpactIndex.fromSnapshot(
      jsonEncode({'blueprint': malformed}),
    )!.forRequirement('R1')!;
    expect(impact.actionIds, ['A1']);
    expect(impact.routeIds, isEmpty);
    expect(impact.destinationIds, isEmpty);
  });
}
