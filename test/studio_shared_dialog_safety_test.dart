import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  for (final scenario in ['save', 'cancel', 'blank-value']) {
    testWidgets('Shared editing dialog safety: $scenario', (tester) async {
      String? result;
      var completed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        result = await editText(
                          context,
                          title: 'Edit screen',
                          initial: 'Original',
                        );

                        completed = true;
                      },
                      child: const Text('Open editor'),
                    ),
                  ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      if (scenario == 'save') {
        await tester.enterText(find.byType(TextFormField), ' Updated value ');

        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(result, 'Updated value');
      } else if (scenario == 'cancel') {
        await tester.enterText(find.byType(TextFormField), 'Unsaved value');

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(result, isNull);
      } else {
        await tester.enterText(find.byType(TextFormField), '   ');

        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(completed, isFalse);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(result, isNull);
      }

      expect(completed, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
