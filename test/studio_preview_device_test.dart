import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_live_preview.dart';

void main() {
  for (final device in ['Mobile', 'Tablet', 'Web', 'Desktop']) {
    testWidgets('Stored preview device restored: $device', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1400);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = StudioController('device-test-$device');
      addTearDown(controller.dispose);

      final draft =
          controller.draft
            ..previewDevice = device
            ..approved = true;

      draft.screens.add(
        StudioScreen(
          id: 'home',
          name: 'Home screen',
          features: ['View information'],
        ),
      );

      draft.selectedScreenId = 'home';

      final original = jsonEncode(draft.toJson());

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

      final picker = find.byKey(const ValueKey('studio-preview-device'));

      String? selected() => tester.widget<DropdownButton<String>>(picker).value;

      expect(selected(), device);

      final next = device == 'Tablet' ? 'Mobile' : 'Tablet';

      tester.widget<DropdownButton<String>>(picker).onChanged!(next);
      await tester.pumpAndSettle();

      expect(selected(), next);
      expect(jsonEncode(draft.toJson()), original);
      expect(controller.localRevision, 0);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Invalid stored device falls back safely', (tester) async {
    final controller = StudioController('invalid-device-test');
    addTearDown(controller.dispose);

    controller.draft
      ..previewDevice = 'Unknown device'
      ..target = 'Tablet';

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

    final picker = find.byKey(const ValueKey('studio-preview-device'));

    expect(tester.widget<DropdownButton<String>>(picker).value, 'Tablet');

    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
