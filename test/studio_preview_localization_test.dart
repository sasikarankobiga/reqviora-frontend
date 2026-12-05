import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_preview_dialog.dart';

void main() {
  testWidgets('Tamil preview controls preserve canonical draft values', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = StudioController('localized-preview');
    addTearDown(controller.dispose);
    final draft = controller.draft;
    draft.screens.add(
      StudioScreen(id: 'home', name: 'Project Home', features: ['Continue']),
    );
    draft.selectedScreenId = 'home';
    draft.previewDevice = 'Mobile';
    final original = jsonEncode(draft.toJson());

    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: const [Locale('en'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('ta'),
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () => showStudioPreview(context, controller, 2),
              child: const Text('Open preview'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open preview'));
    await tester.pumpAndSettle();
    expect(find.text('நேரடி முன்னோட்டம் · படி 2 / 8'), findsOneWidget);
    final device = find.byKey(const ValueKey('studio-preview-device'));
    expect(tester.widget<DropdownButton<String>>(device).value, 'Mobile');
    final options = tester.widget<DropdownButton<String>>(device).items!;
    expect(options.map((item) => item.value), ['Mobile', 'Tablet', 'Web', 'Desktop']);
    expect((options.first.child as Text).data, 'கையடக்கச் சாதனம்');
    expect((options.last.child as Text).data, 'கணினி');

    await tester.tap(find.byTooltip('முன்னோட்டத்தைப் பெரிதாக்கு'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('முன்னோட்ட அளவை மீட்டமை'), findsOneWidget);
    await tester.tap(find.byTooltip('முன்னோட்டத்தை மூடு'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(jsonEncode(draft.toJson()), original);
    expect(controller.localRevision, 0);
    expect(tester.takeException(), isNull);
  });
}
