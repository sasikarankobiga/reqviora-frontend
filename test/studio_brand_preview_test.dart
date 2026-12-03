import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_theme_panel.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_brand_assets.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_live_preview.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  testWidgets('Brand section is independent of theme and keeps saved selections', (tester) async {
    final c = StudioController('brand-section-test');
    addTearDown(c.dispose);
    final primary = c.draft.primaryColor;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: StudioBrandAssets(controller: c),
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Globe'));
    await tester.pumpAndSettle();
    expect(c.draft.logoPreset, 'Globe');
    expect(c.draft.primaryColor, primary);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: StudioThemePanel(controller: c),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('Logo & Assets'), findsNothing);
    expect(tester.takeException(), isNull);
    expect(c.draft.logoPreset, 'Globe');
  });

  testWidgets('Cumulative preview selects screens locally without editing draft', (tester) async {
    final c = StudioController('preview-selection-test');
    addTearDown(c.dispose);
    c.draft.screens.addAll([
      StudioScreen(id: 'one', name: 'Overview', features: ['Summary']),
      StudioScreen(id: 'two', name: 'Details', features: ['Information']),
    ]);
    c.draft.selectedScreenId = 'one';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: StudioLivePreview(controller: c, showScreenPicker: true),
    ))));
    await tester.tap(find.byKey(const ValueKey('studio-preview-screen')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Details').last);
    await tester.pumpAndSettle();
    expect(tester.widget<PreviewPhone>(find.byType(PreviewPhone)).screen?.id, 'two');
    expect(c.draft.selectedScreenId, 'one');
    expect(c.localRevision, 0);
    await tester.tap(find.byKey(const ValueKey('studio-preview-device')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tablet').last);
    await tester.pumpAndSettle();
    expect(tester.widget<PreviewPhone>(find.byType(PreviewPhone)).device, 'Tablet');
    expect(c.localRevision, 0);
  });
}
