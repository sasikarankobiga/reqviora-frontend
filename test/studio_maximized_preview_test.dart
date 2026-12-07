import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_preview_dialog.dart';

void main() {
  for (final approved in [false, true]) {
    testWidgets('Maximize preserves interactive preview: $approved', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1000);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = StudioController('maximize-test-$approved');
      addTearDown(controller.dispose);

      final draft = controller.draft;

      draft.screens.addAll([
        StudioScreen(
          id: 'home',
          name: 'Home screen',
          features: ['Book button'],
        ),
        StudioScreen(
          id: 'details',
          name: 'Book details',
          features: ['Book information'],
        ),
      ]);

      draft.selectedScreenId = 'home';
      draft.previewDevice = 'Mobile';
      draft.approved = approved;

      draft.rules.add(
        StudioRule(screenId: 'home', source: 'Button', target: 'details'),
      );

      final original = jsonEncode(draft.toJson());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => FilledButton(
                    onPressed: () => showStudioPreview(context, controller, 2),
                    child: const Text('Open preview'),
                  ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open preview'));
      await tester.pumpAndSettle();

      final maximize = find.byKey(const ValueKey('studio-preview-maximize'));

      final picker = find.byKey(const ValueKey('studio-preview-screen'));

      final back = find.byKey(const ValueKey('studio-preview-back'));

      String? selected() => tester.widget<DropdownButton<String>>(picker).value;

      expect(selected(), 'home');

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(selected(), 'details');

      final normalWidth =
          tester
              .getSize(find.byKey(const ValueKey('studio-preview-panel')))
              .width;

      await tester.tap(maximize);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Restore preview'), findsOneWidget);
      expect(selected(), 'details');

      final expandedWidth =
          tester
              .getSize(find.byKey(const ValueKey('studio-preview-panel')))
              .width;

      expect(expandedWidth, greaterThan(normalWidth));

      await tester.tap(maximize);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Maximize preview'), findsOneWidget);
      expect(selected(), 'details');

      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();

      expect(selected(), 'home');

      expect(jsonEncode(draft.toJson()), original);
      expect(controller.localRevision, 0);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Close preview'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
