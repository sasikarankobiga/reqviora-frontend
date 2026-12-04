import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_live_preview.dart';

void main() {
  for (final approved in [false, true]) {
    testWidgets('Interactive navigation does not modify draft: $approved', (
      tester,
    ) async {
      final c = StudioController('preview-test');
      addTearDown(c.dispose);

      final d = c.draft;
      d.name = 'Library Project';

      d.screens.addAll([
        StudioScreen(
          id: 'home',
          name: 'Home screen',
          features: ['Book button'],
        ),
        StudioScreen(
          id: 'details',
          name: 'Book details',
          features: ['View book information'],
        ),
      ]);

      d.selectedScreenId = 'home';

      d.rules.add(
        StudioRule(screenId: 'home', source: 'Button', target: 'details'),
      );

      d.approved = approved;

      final before = jsonEncode(d.toJson());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioLivePreview(controller: c, interactive: true),
          ),
        ),
      );

      expect(find.text('Home screen'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Book details'), findsOneWidget);
      expect(d.selectedScreenId, 'home');
      expect(jsonEncode(d.toJson()), before);
      expect(c.localRevision, 0);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
