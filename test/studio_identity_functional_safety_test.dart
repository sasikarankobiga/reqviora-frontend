import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_identity.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'normal',
    'cancel',
    'duplicate',
    'stale-session',
    'stale-revision',
    'approved',
  ]) {
    testWidgets('Identity functional safety: $scenario', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      authSession.signIn('identity-functional-account');

      final controller = studioFor('identity-functional-$scenario');
      final draft = controller.draft;

      draft.name = 'Library project';
      draft.audiences
        ..clear()
        ..addAll(['Library members', 'Library managers']);

      draft.audience = draft.audiences.join(', ');
      draft.approved = scenario == 'approved';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudioIdentityPanel(
                controller: controller,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      if (scenario == 'approved') {
        expect(find.byType(EditableChip), findsNothing);
        expect(find.byTooltip('Rename'), findsNothing);
        expect(find.byTooltip('Remove'), findsNothing);

        final fields = tester.widgetList<TextFormField>(
          find.byType(TextFormField),
        );

        expect(fields, isNotEmpty);

        for (final field in fields) {
          expect(field.enabled, isFalse);
        }

        for (final chip in tester.widgetList<FilterChip>(
          find.byType(FilterChip),
        )) {
          expect(chip.onSelected, isNull);
        }

        expect(
          draft.audiences,
          ['Library members', 'Library managers'],
        );

        expect(tester.takeException(), isNull);
        return;
      }

      final audience = find.byWidgetPredicate(
        (widget) =>
            widget is EditableChip &&
            widget.label == 'Library members',
      );

      final rename = find.descendant(
        of: audience,
        matching: find.byTooltip('Rename'),
      );

      expect(rename, findsOneWidget);

      await tester.ensureVisible(rename);
      await tester.pumpAndSettle();
      await tester.tap(rename);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('edit-audience-field')),
        scenario == 'duplicate'
            ? 'Library managers'
            : 'Registered readers',
      );

      if (scenario == 'stale-session') {
        authSession.signOut();
        authSession.signIn('another-identity-account');
      }

      if (scenario == 'stale-revision') {
        controller.change(() {
          draft.name = 'Updated library project';
        });
      }

      await tester.tap(
        find.widgetWithText(
          scenario == 'cancel' ? TextButton : FilledButton,
          scenario == 'cancel' ? 'Cancel' : 'Save',
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);

      if (scenario == 'normal') {
        expect(
          draft.audiences,
          ['Registered readers', 'Library managers'],
        );

        expect(
          draft.audience,
          'Registered readers, Library managers',
        );
      } else {
        expect(
          draft.audiences,
          ['Library members', 'Library managers'],
        );
      }

      expect(tester.takeException(), isNull);
    });
  }
}