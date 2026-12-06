import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

Future<void> exerciseComponentEditing(
  WidgetTester tester,
  StudioScreen screen,
  String feature,
  String label,
  Future<void> Function(WidgetTester, Finder) tap,
) async {
  if (screen.elements.length == 1) {
    await tap(tester, find.widgetWithText(OutlinedButton, 'Add component'));
    await tap(tester, find.widgetWithText(SimpleDialogOption, 'Card'));
  }
  expect(screen.elements.length, greaterThan(1));

  final layer = find.byKey(ValueKey('layer-${screen.id}-$feature'));
  await tap(tester, find.descendant(of: layer, matching: find.text(feature)));
  final dialog = find.byType(Dialog);
  Finder inside(Finder finder) => find.descendant(of: dialog, matching: finder);
  final field = find.byKey(ValueKey('label-${screen.id}-$feature'));
  await tester.ensureVisible(field);
  await tester.enterText(field, label);
  await tap(tester, inside(find.byTooltip('Align center')));
  for (final (property, minimum, maximum, initial) in [
    ('width', 40.0, 100.0, 100),
    ('spacing', 0.0, 24.0, 0),
    ('opacity', 25.0, 100.0, 100),
  ]) {
    final slider = inside(
      find.byWidgetPredicate(
        (widget) =>
            widget is Slider && widget.min == minimum && widget.max == maximum,
      ),
    );
    await tap(tester, slider);
    expect(screen.properties[feature]?[property], isNot(initial));
    expect(
      screen.properties[feature]?[property],
      inInclusiveRange(minimum, maximum),
    );
  }
  final style = find.byKey(ValueKey('style-$feature-Minimal'));
  await tap(tester, style);
  await tap(tester, find.text('Glass').last);

  final index = screen.elements.indexOf(feature);
  final movesDown = index < screen.elements.length - 1;
  final newIndex = index + (movesDown ? 1 : -1);
  await tap(
    tester,
    inside(find.text(movesDown ? 'Move layer down' : 'Move layer up')),
  );
  expect(screen.elements[newIndex], feature);
  expect(screen.properties[feature]?['alignment'], 'center');
  expect(screen.properties[feature]?['style'], 'Glass');
  await tap(tester, inside(find.widgetWithIcon(IconButton, Icons.close)));
}

void expectComponentPreviewLayout(
  String label,
  Map<String, dynamic> properties,
) {
  final panel = find.byKey(const ValueKey('studio-preview-panel'));
  expect(panel, findsOneWidget);
  final text = find.descendant(of: panel, matching: find.text(label));
  expect(text, findsOneWidget);
  final width = (properties['width'] as num) / 100;
  final opacity = (properties['opacity'] as num) / 100;
  final spacing = (properties['spacing'] as num).toDouble();
  expect(
    find.ancestor(
      of: text,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is FractionallySizedBox &&
            widget.widthFactor == width &&
            widget.alignment == Alignment.center,
      ),
    ),
    findsOneWidget,
  );
  expect(
    find.ancestor(
      of: text,
      matching: find.byWidgetPredicate(
        (widget) => widget is Opacity && widget.opacity == opacity,
      ),
    ),
    findsOneWidget,
  );
  expect(
    find.ancestor(
      of: text,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Padding &&
            widget.padding == EdgeInsets.only(top: spacing),
      ),
    ),
    findsOneWidget,
  );
}
