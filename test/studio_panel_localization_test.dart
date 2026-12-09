import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_pack_library.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_step_health.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_interactions_v10.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  testWidgets('Tamil color dialog localizes controls and keeps its label', (
    tester,
  ) async {
    int? appliedColor;
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: const [Locale('en'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('ta'),
        home: Scaffold(
          body: ColorEditor(
            label: 'Custom brand',
            value: 0xFF123456,
            onChanged: (value) => appliedColor = value,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Custom brand'));
    await tester.pumpAndSettle();
    expect(find.text('Custom brand நிறத்தை மாற்று'), findsOneWidget);
    expect(find.text('சிவப்பு'), findsOneWidget);
    expect(find.text('பச்சை'), findsOneWidget);
    expect(find.text('நீலம்'), findsOneWidget);
    expect(find.text('ரத்து செய்'), findsOneWidget);
    await tester.tap(find.text('பயன்படுத்து'));
    await tester.pumpAndSettle();
    expect(appliedColor, 0xFF123456);
  });

  testWidgets('Tamil component placement preserves the canonical value', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final c = StudioController('panel-locale-pack');
    addTearDown(c.dispose);
    final primary = c.draft.primaryColor;
    await tester.pumpWidget(MaterialApp(
      supportedLocales: const [Locale('en'), Locale('ta')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      locale: const Locale('ta'),
      home: Scaffold(body: SingleChildScrollView(
        child: StudioPackLibrary(controller: c),
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.text('கூறு வடிவமைப்புத் தொகுப்புகள்'), findsOneWidget);
    final bottom = find.byKey(const ValueKey('navigation-Bottom'));
    await tester.ensureVisible(bottom);
    await tester.tap(bottom);
    await tester.pumpAndSettle();
    expect(c.draft.navigationPlacement, 'Bottom');
    expect(c.draft.primaryColor, primary);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tamil health and behaviors keep user-authored names intact', (
    tester,
  ) async {
    final c = StudioController('panel-locale-health');
    addTearDown(c.dispose);
    c.draft.screens.add(StudioScreen(
      id: 'home', name: 'Custom Screen', features: ['Custom Feature'],
    ));
    c.draft.selectedScreenId = 'home';
    await tester.pumpWidget(MaterialApp(
      supportedLocales: const [Locale('en'), Locale('ta')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      locale: const Locale('ta'),
      home: Scaffold(body: SingleChildScrollView(child: Column(children: [
        StudioStepHealth(controller: c, step: 6),
        StudioInteractionsV10(controller: c),
      ]))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('திட்ட அமைப்புச் சரிபார்ப்பு'), findsOneWidget);
    expect(find.text('கூறுகளின் நடத்தைகள்'), findsOneWidget);
    expect(c.draft.screens.single.name, 'Custom Screen');
    expect(c.draft.screens.single.features, ['Custom Feature']);
    expect(c.localRevision, 0);
    expect(tester.takeException(), isNull);
  });
}
