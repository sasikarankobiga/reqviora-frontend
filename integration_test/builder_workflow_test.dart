import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

const _brief = 'A booking application for students to reserve study rooms.';
const _feature = 'Reserve study room';
const _feedback = 'Reservation preview only';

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

  // Preparation produces suggested screens. Retain a single screen via
  // rendered remove actions; no direct mutation of the controller or API.
  final c = studioFor(id);
  expect(c.draft.screens, isNotEmpty);
  while (c.draft.screens.length > 1) {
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
  await _tap(tester, find.text('Continue: summary'));
  await _wait(tester, find.text('Screens & Features Summary'));
  expect(c.draft.screens.single.features, contains(_feature));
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
  await _tap(tester, find.text('Save & continue'));

  await _step(tester, id, 7);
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
  await verifyBuilderReadback(api, id);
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
  expect(draft.screens, hasLength(1));
  expect(draft.screens.single.features, contains(_feature));
  expect(draft.palette, 'Ocean Blue');
  expect(draft.logoPreset, 'Globe');
  expect(draft.componentPack, 'Minimal');
  expect(draft.navigationPlacement, 'Bottom');
  expect(draft.rules.single.message, _feedback);
  expect(draft.approved, isFalse);
  expect(response['approvedRevisionId'], isNull);
}

/** Preserve the framework's existing handler and fail on every captured error.
 *  The web integration driver otherwise reports only a count of exceptions.
 */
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
