import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  for (final kind in ['Chip', 'Table', 'Modal', 'Toast', 'Chart']) {
    testWidgets('$kind preview displays its edited label', (tester) async {
      final draft = StudioDraft();
      final screen = StudioScreen(
        id: 'screen-1',
        name: 'Home',
        features: [kind],
        elements: [kind],
        properties: {
          kind: {'kind': kind, 'label': 'Reviewed $kind'},
        },
        generated: true,
      );
      draft.screens.add(screen);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: PreviewPhone(draft: draft, screen: screen)),
          ),
        ),
      );
      expect(find.text('Reviewed $kind'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  final scenarios = <String, Map<String, dynamic>>{
    'invalid-types': {'style': 42, 'width': true, 'opacity': [], 'spacing': {}},
    'numeric-strings': {'width': '80', 'opacity': '75', 'spacing': '12'},
    'non-finite-values': {
      'width': double.infinity,
      'opacity': double.nan,
      'spacing': double.negativeInfinity,
    },
    'out-of-range-values': {'width': -500, 'opacity': 200, 'spacing': -100},
    'valid-values': {'style': 'Soft', 'width': 80, 'opacity': 90, 'spacing': 8},
  };

  for (final entry in scenarios.entries) {
    testWidgets('Preview property safety: ${entry.key}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final draft = StudioDraft();

      final properties = <String, dynamic>{
        'kind': 'Button',
        'label': 'Save book',
        ...entry.value,
      };

      final screen = StudioScreen(
        id: 'screen-1',
        name: 'Home',
        features: ['Save book'],
        elements: ['Save book'],
        properties: {'Save book': properties},
        generated: true,
      );

      draft.screens.add(screen);

      final original = Map<String, dynamic>.from(properties);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: PreviewPhone(draft: draft, screen: screen)),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Save book'), findsOneWidget);
      expect(tester.takeException(), isNull);

      for (final key in original.keys) {
        final value = original[key];
        final current = screen.properties['Save book']![key];

        if (value is double && value.isNaN) {
          expect(current, isA<double>());
          expect((current as double).isNaN, isTrue);
        } else {
          expect(current, value);
        }
      }
    });
  }
}
