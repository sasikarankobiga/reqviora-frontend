import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_ai_repository.dart';

Map<String, dynamic> suggestions() => {
  'schemaVersion': '1.0',
  'audiences': ['Students'],
  'roles': ['Reader'],
  'features': ['Search'],
  'screens': ['Home', 'Results'],
  'navigation': [
    {'from': 'Home', 'to': 'Results', 'trigger': 'Search'},
  ],
  'nextSteps': ['Review'],
};

void main() {
  test('Valid navigation suggestions remain pending for review', () {
    final result = parseStudioBuilderSuggestions(jsonEncode(suggestions()));
    expect(result.where((item) => item['kind'] == 'navigation').length, 1);
    expect(result.every((item) => item['status'] == 'pending'), isTrue);
  });

  test('Rejects duplicate navigation suggestions', () {
    final raw = suggestions();
    final routes = raw['navigation'] as List<Map<String, String>>;
    routes.add(Map<String, String>.of(routes.first));
    expect(
      () => parseStudioBuilderSuggestions(jsonEncode(raw)),
      throwsFormatException,
    );
  });

  test('Rejects C1 control characters in suggestions and triggers', () {
    final raw = suggestions()..['features'] = ['Search\u0085'];
    expect(
      () => parseStudioBuilderSuggestions(jsonEncode(raw)),
      throwsFormatException,
    );
    final route = suggestions()..['navigation'] = [
      {'from': 'Home', 'to': 'Results', 'trigger': 'Search\u009f'},
    ];
    expect(
      () => parseStudioBuilderSuggestions(jsonEncode(route)),
      throwsFormatException,
    );
  });
}
