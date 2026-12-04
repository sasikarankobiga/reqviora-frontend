import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_builder.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'add-screen',
    'duplicate-screen',
    'rename-screen',
    'remove-screen',
    'approved',
    'duplicate-feature',
    'stale-revision',
  ]) {
    testWidgets('Builder screen safety: $scenario', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1400);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      authSession.signIn('builder-test-account');

      final projectId = 'builder-safety-$scenario';

      final draft =
          StudioDraft()
            ..name = 'Library Project'
            ..idea = 'Help students find books'
            ..audience = 'Students'
            ..highestStep = 2
            ..screenSuggestionsShown = true
            ..approved = scenario == 'approved';

      draft.screens.addAll([
        StudioScreen(
          id: 'screen-1',
          name: 'Library Home',
          features: ['Search books'],
        ),
        StudioScreen(
          id: 'screen-2',
          name: 'Book Details',
          features: ['Read book'],
        ),
      ]);

      draft.selectedScreenId = 'screen-1';
      draft.framePositions['screen-1'] = [40.0, 40.0];

      draft.rules.add(
        StudioRule(
          screenId: 'screen-1',
          source: 'Search books',
          target: 'screen-2',
        ),
      );

      final api = ApiClient(
        MockClient((request) async {
          if (request.url.path.endsWith('/drafts/current')) {
            return http.Response(
              jsonEncode({
                'draft': {'studioV7': draft.toJson()},
                'concurrencyToken': 'builder-test-token',
              }),
              200,
            );
          }

          if (request.url.path.endsWith('/projects/$projectId')) {
            return http.Response(
              jsonEncode({'id': projectId, 'name': 'Library Project'}),
              200,
            );
          }

          return http.Response('{}', 404);
        }),
      );

      addTearDown(api.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: StudioBuilderPage(projectId: projectId, step: 2),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final controller = studioFor(projectId);

      expect(controller.loaded, isTrue);

      final current = controller.draft;

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> submitDialog(String value) async {
        final field = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        );

        await tester.enterText(field, value);

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Save'),
          ),
        );

        await tester.pumpAndSettle();
      }

      if (scenario == 'approved') {
        final before = jsonEncode(current.toJson());

        final addButton = find.ancestor(
          of: find.text('Add screen'),
          matching: find.byType(OutlinedButton),
        );

        expect(tester.widget<OutlinedButton>(addButton).onPressed, isNull);

        for (final button in tester.widgetList<IconButton>(
          find.byWidgetPredicate(
            (widget) => widget is IconButton && widget.tooltip == 'Remove',
          ),
        )) {
          expect(button.onPressed, isNull);
        }

        expect(jsonEncode(current.toJson()), before);
      } else if (scenario == 'duplicate-feature') {
        await tapVisible(find.text('Continue: features'));

        await tapVisible(find.text('Add feature'));

        await submitDialog(' SEARCH BOOKS ');

        expect(current.screens.first.features, ['Search books']);

        expect(
          find.text('A feature with this name already exists.'),
          findsOneWidget,
        );
      } else if (scenario == 'rename-screen') {
        await tapVisible(find.byTooltip('Rename').first);

        await submitDialog('Student Library');

        expect(current.screens.first.name, 'Student Library');

        expect(current.screens.first.id, 'screen-1');
      } else if (scenario == 'remove-screen') {
        await tapVisible(find.byTooltip('Remove').first);

        expect(
          current.screens.any((screen) => screen.id == 'screen-1'),
          isFalse,
        );

        expect(current.rules, isEmpty);

        expect(current.framePositions.containsKey('screen-1'), isFalse);

        expect(current.selectedScreenId, 'screen-2');
      } else {
        await tapVisible(find.text('Add screen'));

        if (scenario == 'stale-revision') {
          controller.change(() => current.name = 'Updated Library');

          await submitDialog('New Screen');

          expect(current.screens.length, 2);
        } else if (scenario == 'duplicate-screen') {
          await submitDialog(' LIBRARY HOME ');

          expect(current.screens.length, 2);

          expect(
            find.text('A screen with this name already exists.'),
            findsOneWidget,
          );
        } else {
          await submitDialog('Search Results');

          expect(current.screens.length, 3);
          expect(current.screens.last.name, 'Search Results');
        }
      }

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
