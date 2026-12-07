import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_stitch_dialog.dart';

void main() {
  testWidgets('Tamil Stitch controls preserve canonical device and draft', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = StudioController('localized-stitch');
    addTearDown(controller.dispose);
    controller.draft.target = 'Mobile';
    final before = jsonEncode(controller.draft.toJson());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          locale: const Locale('ta'),
          home: Scaffold(body: StudioStitchDialog(controller: controller)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Google Stitch · வடிவமைப்பு உருவாக்கம்'), findsOneWidget);
    expect(find.text('திரைகளை உருவாக்கு'), findsOneWidget);
    expect(find.text('மூடு'), findsOneWidget);
    final dropdown = find.byType(DropdownButton<String>);
    final widget = tester.widget<DropdownButton<String>>(dropdown);
    expect(widget.value, 'MOBILE');
    expect(widget.items!.map((item) => item.value), [
      'MOBILE',
      'DESKTOP',
      'TABLET',
      'AGNOSTIC',
    ]);
    expect((widget.items!.first.child as Text).data, 'கையடக்கச் சாதனம்');
    expect(jsonEncode(controller.draft.toJson()), before);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
