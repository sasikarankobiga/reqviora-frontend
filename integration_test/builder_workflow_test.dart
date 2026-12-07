import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_visual_canvas.dart';

import 'builder_canvas_checks.dart';
import 'builder_responsive_checks.dart';

const _brief = 'A booking application for students to reserve study rooms.';
const _multiScreen = bool.fromEnvironment('REQVIORA_MULTI_SCREEN_SMOKE');
const _screenCount = _multiScreen ? 2 : 1;
const _feature = _multiScreen ? 'Continue booking button' : 'Reserve study room';
const _feedback = 'Reservation preview only';
const _editedComponentLabel = 'Reserve an available study room';

Future<void> _wait(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 150; attempt++) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  fail('Builder acceptance missing $finder at '
      '${appRouter.routeInformationProvider.value.uri.path}');
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _wait(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _step(WidgetTester tester, String id, int step) async {
  await _wait(tester, find.text('STEP $step OF 8'));
  expect(appRouter.routeInformationProvider.value.uri.path,
      '/projects/$id/studio/$step');
  expect(studioFor(id).draft.highestStep, greaterThanOrEqualTo(step));
  // Every builder page must provide the real cumulative preview.
  await _tap(tester, find.byKey(const ValueKey('studio-step-preview')));
  await _wait(tester, find.text('Live preview · Step $step of 8'));
  await _tap(tester, find.byTooltip('Close preview'));
  debugPrint('Builder browser acceptance: rendered step $step and preview');
}

Future<void> exerciseBuilderJourney(
  WidgetTester tester,
  ApiClient api,
  String id,
) async {
  final brief = find.byKey(ValueKey('idea-$id'));
  await _wait(tester, brief);
  await tester.ensureVisible(brief);
  await tester.enterText(brief, _brief);
  await _tap(tester, find.text('Prepare & Continue'));

  await _step(tester, id, 1);
  expect(studioFor(id).draft.audiences, isNotEmpty);
  await _tap(tester, find.text('Save & continue'));
  await _step(tester, id, 2);

  // Preparation produces suggested screens. Retain the scenario's screen count via
  // rendered remove actions; no direct mutation of the controller or API.
  final c = studioFor(id);
  expect(c.draft.screens.length, greaterThanOrEqualTo(_screenCount));
  while (c.draft.screens.length > _screenCount) {
    final before = c.draft.screens.length;
    await _tap(tester, find.byTooltip('Remove').last);
    expect(c.draft.screens.length, before - 1);
  }
  await _tap(tester, find.text('Continue: features'));
  await _tap(tester, find.text('Add feature'));
  final field = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextFormField),
  );
  await _wait(tester, field);
  await tester.enterText(field, _feature);
  await _tap(tester, find.descendant(
    of: find.byType(AlertDialog), matching: find.text('Save'),
  ));
  if (_multiScreen) {
    // Every retained screen needs a confirmed feature, not only the first.
    final second = c.draft.screens.last;
    await _tap(tester, find.widgetWithText(ListTile, second.name));
    await _tap(tester, find.text('Add feature'));
    await _wait(tester, field);
    await tester.enterText(field, 'Booking details card');
    await _tap(tester, find.descendant(
      of: find.byType(AlertDialog), matching: find.text('Save'),
    ));
    expect(second.features, contains('Booking details card'));
    await _tap(tester, find.widgetWithText(ListTile, c.draft.screens.first.name));
  }
  expect(c.draft.screens.every((s) => s.features.isNotEmpty), isTrue);
  await _tap(tester, find.text('Continue: summary'));
  await _wait(tester, find.text('Screens & Features Summary'));
  expect(c.draft.screens.first.features, contains(_feature));
  await _tap(tester, find.text('Save & continue'));

  await _step(tester, id, 3);
  await _tap(tester, find.text('Ocean Blue'));
  expect(c.draft.palette, 'Ocean Blue');
  await _tap(tester, find.text('Save & continue'));

  await _step(tester, id, 4);
  await _tap(tester, find.widgetWithText(ChoiceChip, 'Globe'));
  expect(c.draft.logoPreset, 'Globe');
  await _tap(tester, find.text('Save & continue'));

  await _step(tester, id, 5);
  await _tap(tester, find.byKey(const ValueKey('use-Minimal')));
  await _tap(tester, find.byKey(const ValueKey('navigation-Bottom')));
  expect(c.draft.componentPack, 'Minimal');
  expect(c.draft.navigationPlacement, 'Bottom');
  await _tap(tester, find.text('Save & continue'));

  await _step(tester, id, 6);
  await _tap(tester, find.text('Add rule'));
  final feedback = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextFormField),
  );
  await _wait(tester, feedback);
  await tester.enterText(feedback, _feedback);
  await _tap(tester, find.descendant(
    of: find.byType(AlertDialog), matching: find.text('Save'),
  ));
  expect(c.draft.rules.single.action, 'Popup');
  expect(c.draft.rules.single.message, _feedback);
  if (_multiScreen) await _exerciseMultiScreen(tester, c);
  await _tap(tester, find.text('Save & continue'));

  await _step(tester, id, 7);
  final screenId = c.draft.screens.first.id;
  final frame = find.byKey(ValueKey('canvas-frame-$screenId'));
  await _wait(tester, frame);
  await tester.ensureVisible(frame);
  await tester.pumpAndSettle();
  final previous = c.draft.framePositions[screenId];
  final header = frame.hitTestable();
  expect(header, findsOneWidget);
  final drag = await tester.startGesture(tester.getCenter(header));
  // The surrounding Builder scrolls vertically. Win the drag on the header
  // before adding a vertical movement.
  await drag.moveBy(const Offset(35, 0));
  await tester.pump();
  await drag.moveBy(const Offset(65, 30));
  await tester.pump();
  await drag.up();
  await tester.pumpAndSettle();
  final moved = c.draft.framePositions[screenId];
  expect(moved, isNotNull);
  expect(moved, isNot(equals(previous)));
  final canvas = find.byType(StudioVisualCanvas);
  Finder control(String label) =>
      find.descendant(of: canvas, matching: find.byTooltip(label));
  await _tap(tester, control('Undo'));
  expect(c.draft.framePositions[screenId], previous);
  await _tap(tester, control('Redo'));
  expect(c.draft.framePositions[screenId], moved);
  await exerciseComponentEditing(
    tester,
    c.draft.screens.first,
    _feature,
    _editedComponentLabel,
    _tap,
  );
  await _tap(tester, find.byKey(const ValueKey('studio-step-preview')));
  await _wait(tester, find.text(_editedComponentLabel));
  expectComponentPreviewLayout(
    _editedComponentLabel,
    c.draft.screens.first.properties[_feature]!,
  );
  await _tap(tester, find.byTooltip('Close preview'));
  await _tap(tester, find.text('Review designs'));
  await _step(tester, id, 8);
  await _wait(tester, find.text('Review Summary'));
  for (var i = 0; i < 5; i++) {
    await _tap(tester, find.text('Next review'));
  }
  await _wait(tester, find.text('Second Brain working draft ZIP'));
  expect(find.text('Working draft · not approved'), findsOneWidget);
  expect(find.text('Official approval & revision'), findsOneWidget);
  expect(c.draft.approved, isFalse);
  expect(c.draft.validate(), isEmpty);
  await _tap(tester, find.text('Export draft ZIP'));
  await _wait(tester, find.textContaining('working-draft files.'));
  await verifyBuilderReadback(api, id);
  if (_multiScreen) {
    await exerciseResponsiveBuilder(tester, id, _wait, _tap);
  }
  // The enclosing diagnostics guard checks every captured Flutter error.
}

Future<void> verifyBuilderReadback(ApiClient api, String id) async {
  final response = await api.get('/api/projects/$id/drafts/current') as Map;
  final envelope = response['draft'] as Map;
  final draft = StudioDraft.fromJson(
    Map<String, dynamic>.from(envelope['studioV7'] as Map),
  );
  expect(response['concurrencyToken'], isNotEmpty);
  expect(draft.highestStep, 8);
  expect(draft.typedBrief, _brief);
  expect(draft.screens, hasLength(_screenCount));
  expect(draft.screens.first.features, contains(_feature));
  expect(draft.palette, 'Ocean Blue');
  expect(draft.logoPreset, 'Globe');
  expect(draft.componentPack, 'Minimal');
  expect(draft.navigationPlacement, 'Bottom');
  expect(draft.framePositions[draft.screens.first.id],
      studioFor(id).draft.framePositions[draft.screens.first.id]);
  expect(draft.framePositions[draft.screens.first.id], isNotNull);
  expect(draft.screens.first.properties[_feature]?['label'], _editedComponentLabel);
  final actual = draft.screens.first;
  final edited = studioFor(id).draft.screens.first;
  expect(actual.elements, edited.elements);
  expect(actual.properties[_feature]?['style'], 'Glass');
  expect(actual.properties[_feature]?['alignment'], 'center');
  for (final property in ['width', 'spacing', 'opacity']) {
    expect(actual.properties[_feature]?[property], edited.properties[_feature]?[property]);
  }
  expect(draft.rules.singleWhere((r) => r.action == 'Popup').message, _feedback);
  if (_multiScreen) {
    expect(draft.screens.last.features, contains('Booking details card'));
    final route = draft.rules.singleWhere((r) => r.action == 'Navigate');
    expect(route.screenId, draft.screens.first.id);
    expect(route.source, _feature);
    expect(route.target, draft.screens.last.id);
  } else {
    expect(draft.rules, hasLength(1));
  }
  expect(draft.approved, isFalse);
  expect(response['approvedRevisionId'], isNull);
}

// Actual canvas and preview clicks; do not invoke widget callbacks directly.
Future<void> _exerciseMultiScreen(WidgetTester tester, StudioController c) async {
  final d = c.draft;
  final source = d.screens.first;
  final target = d.screens.last;
  final canvas = find.byType(StudioVisualCanvas);
  Finder insideCanvas(Finder finder) => find.descendant(of: canvas, matching: finder);
  await _tap(tester, insideCanvas(find.byTooltip('Fit all')));
  await _tap(tester, insideCanvas(find.byKey(ValueKey('canvas-frame-${source.id}'))));
  final sourcePhone = insideCanvas(find.byWidgetPredicate(
    (widget) => widget is PreviewPhone && widget.screen?.id == source.id,
  ));
  await _tap(tester, find.descendant(of: sourcePhone, matching: find.text(_feature)));
  await _wait(tester, find.text('Choose destination for $_feature · Cancel'));
  await _tap(tester, insideCanvas(find.byKey(ValueKey('canvas-frame-${target.id}'))));
  final route = d.rules.singleWhere((r) => r.action == 'Navigate');
  expect(route.screenId, source.id);
  expect(route.source, _feature);
  expect(route.target, target.id);
  expect(d.selectedScreenId, source.id);

  final before = jsonEncode(d.toJson());
  final revision = c.localRevision;
  await _tap(tester, find.byKey(const ValueKey('studio-step-preview')));
  await _wait(tester, find.text('Live preview · Step 6 of 8'));
  final dialog = find.byKey(const ValueKey('studio-preview-panel'));
  final picker = find.byKey(const ValueKey('studio-preview-screen'));
  String? selected() => tester.widget<DropdownButton<String>>(picker).value;
  final button = find.descendant(of: dialog, matching: find.text(_feature));
  final back = find.byKey(const ValueKey('studio-preview-back'));
  expect(selected(), source.id);
  await _tap(tester, button);
  if (find.byType(AlertDialog).evaluate().isNotEmpty) {
    await _tap(tester, find.descendant(
      of: find.byType(AlertDialog), matching: find.text('Close'),
    ));
  }
  expect(selected(), target.id);
  await _tap(tester, back);
  expect(selected(), source.id);
  await _tap(tester, button);
  if (find.byType(AlertDialog).evaluate().isNotEmpty) {
    await _tap(tester, find.descendant(
      of: find.byType(AlertDialog), matching: find.text('Close'),
    ));
  }
  expect(selected(), target.id);
  await _tap(tester, find.byKey(const ValueKey('studio-preview-reset')));
  expect(selected(), source.id);
  expect(tester.widget<OutlinedButton>(back).onPressed, isNull);
  await _tap(tester, find.byTooltip('Close preview'));
  expect(jsonEncode(d.toJson()), before);
  expect(c.localRevision, revision);
}

/// Preserve the framework's existing handler and fail on every captured error.
/// The web integration driver otherwise reports only a count of exceptions.
Future<void> withBrowserErrorDiagnostics(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  final previous = FlutterError.onError;
  final errors = <String>[];
  var count = 0;
  FlutterError.onError = (details) {
    count++;
    if (errors.length < 6) {
      final route = appRouter.routeInformationProvider.value.uri.path;
      final description = details.toString();
      final bounded = description.length > 3500
          ? description.substring(0, 3500)
          : description;
      errors.add('Flutter error $count at $route:\n$bounded');
    }
    // Keep normal test binding accounting; do not suppress framework errors.
    previous?.call(details);
  };
  try {
    await action();
  } finally {
    FlutterError.onError = previous;
    final pending = tester.takeException();
    if (count != 0 || pending != null) {
      fail('Browser reported $count Flutter errors. Pending: $pending\n'
          '${errors.join('\n\n')}');
    }
  }
}
