import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_live_preview.dart';

void main() {
  for (final approved in [false, true]) {
    testWidgets('Preview Back and Reset preserve draft: $approved', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1400);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = StudioController('history-test-$approved');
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
      draft.approved = approved;

      draft.rules.add(
        StudioRule(screenId: 'home', source: 'Button', target: 'details'),
      );

      final before = jsonEncode(draft.toJson());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudioLivePreview(
                controller: controller,
                interactive: true,
                showScreenPicker: true,
              ),
            ),
          ),
        ),
      );

      final picker = find.byKey(const ValueKey('studio-preview-screen'));

      final back = find.byKey(const ValueKey('studio-preview-back'));

      final reset = find.byKey(const ValueKey('studio-preview-reset'));

      String? selected() => tester.widget<DropdownButton<String>>(picker).value;

      expect(selected(), 'home');
      expect(tester.widget<OutlinedButton>(back).onPressed, isNull);

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(selected(), 'details');

      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();

      expect(selected(), 'home');

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(selected(), 'details');

      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();

      expect(selected(), 'home');

      expect(tester.widget<OutlinedButton>(back).onPressed, isNull);

      expect(jsonEncode(draft.toJson()), before);
      expect(controller.localRevision, 0);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
