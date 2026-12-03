import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_models.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  test('Navigation placement roundtrips and legacy drafts keep Auto', () {
    final d = StudioDraft()..navigationPlacement = 'Sidebar';
    final raw = d.toJson();
    expect(StudioDraft.fromJson(raw).navigationPlacement, 'Sidebar');
    raw.remove('navigationPlacement');
    expect(StudioDraft.fromJson(raw).navigationPlacement, 'Auto');
    raw['navigationPlacement'] = 'invalid';
    expect(StudioDraft.fromJson(raw).navigationPlacement, 'Auto');
  });
  testWidgets('Each explicit navigation placement appears in the preview', (tester) async {
    final d = StudioDraft();
    d.screens.add(StudioScreen(id: 'home', name: 'Home'));
    for (final placement in ['Bottom', 'Top', 'Sidebar', 'None']) {
      d.navigationPlacement = placement;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
        child: PreviewPhone(draft: d, screen: d.screens.first),
      ))));
      expect(find.byKey(ValueKey('project-navigation-$placement')), placement == 'None' ? findsNothing : findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
