import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_pack_library.dart';

void main() {
  testWidgets('Pack editing is explicit and preserves project colors and other components', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = StudioController('gallery-test');
    addTearDown(c.dispose);
    c.draft.customPacks['Aurora'] = {'Input': 'Soft'};
    final color = c.draft.primaryColor;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
      child: StudioPackLibrary(controller: c),
    ))));
    expect(find.byKey(const ValueKey('replace-Button')), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('edit-Aurora')));
    await tester.tap(find.byKey(const ValueKey('edit-Aurora')));
    await tester.pumpAndSettle();
    final replace = find.byKey(const ValueKey('replace-Button'));
    await tester.ensureVisible(replace);
    await tester.tap(replace);
    await tester.pumpAndSettle();
    final alternative = find.byKey(const ValueKey('alternative-Outline'));
    await tester.ensureVisible(alternative);
    await tester.tap(alternative);
    await tester.pumpAndSettle();
    expect(c.draft.customPacks['Aurora'], {'Input': 'Soft'});
    final save = find.widgetWithText(FilledButton, 'Save & use pack');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(c.draft.customPacks['Aurora'], {'Input': 'Soft', 'Button': 'Outline'});
    expect(c.draft.overrides, {'Input': 'Soft', 'Button': 'Outline'});
    expect(c.draft.primaryColor, color);
    expect(find.byKey(const ValueKey('replace-Button')), findsNothing);
  });
}
