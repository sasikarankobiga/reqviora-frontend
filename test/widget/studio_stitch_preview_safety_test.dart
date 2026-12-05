import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_stitch_dialog.dart';

const project = '11111111-1111-4111-8111-111111111111';

const design = {'designRef': 'opaque-reference', 'name': 'Library Dashboard'};

const screen = {
  'id': 'stitch-1234567890abcdef12345678',
  'name': 'Library Dashboard',
  'features': <String>[],
  'elements': ['Button'],
  'properties': {
    'Button': {'kind': 'Button', 'label': 'Continue'},
  },
  'generated': true,
};

void main() {
  for (final deviceRace in [false, true]) {
    for (final tamil in [false, true]) {
    testWidgets(
      '${deviceRace ? 'Stitch locks device changes during preview and invalidates preview on device change' : 'Changed draft blocks import from stale Stitch preview'} (${tamil ? 'ta' : 'en'})',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 1400);

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        authSession.signIn('test-session');
        addTearDown(authSession.signOut);

        final draft = StudioDraft()..name = 'Library';

        draft.stitchDesigns.add(Map<String, String>.from(design));

        final operations = <String>[];
        final previewRelease = Completer<void>();

        final api = ApiClient(
          MockClient((request) async {
            final path = request.url.path;

            Object payload;

            if (request.method == 'GET') {
              if (path.endsWith('/drafts/current')) {
                payload = {
                  'draft': {'studioV7': draft.toJson()},
                  'concurrencyToken': 'revision',
                };
              } else {
                payload = {'id': project, 'name': 'Library'};
              }
            } else {
              final operation = request.url.pathSegments.last;

              operations.add(operation);
              if (deviceRace && operation == 'import-preview') {
                await previewRelease.future;
              }

              expect(jsonDecode(request.body), {
                'designRef': 'opaque-reference',
              });

              payload = switch (operation) {
                'retrieve' => design,
                'import-preview' => screen,
                _ => throw StateError('Unexpected operation: $operation'),
              };
            }

            return http.Response(jsonEncode(payload), 200);
          }),
        );

        addTearDown(api.dispose);

        final controller = StudioController(project);
        addTearDown(controller.dispose);

        await controller.load(api);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(api)],
            child: MaterialApp(
              locale: Locale(tamil ? 'ta' : 'en'),
              supportedLocales: const [Locale('en'), Locale('ta')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Scaffold(body: StudioStitchDialog(controller: controller)),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final reference = find.widgetWithText(ListTile, 'Library Dashboard');

        await tester.ensureVisible(reference);
        await tester.tap(reference);
        if (deviceRace) {
          await tester.pump();
          final dropdown = find.byType(DropdownButton<String>);
          expect(
            tester.widget<DropdownButton<String>>(dropdown).onChanged,
            isNull,
          );
          await tester.tap(reference, warnIfMissed: false);
          expect(operations, ['retrieve', 'import-preview']);
          previewRelease.complete();
        }
        await tester.pumpAndSettle();

        expect(operations, ['retrieve', 'import-preview']);
        expect(
          find.text(tamil ? 'திருத்தக்கூடிய முன்னோட்டம் பெறப்பட்டது.' : 'Editable semantic preview received.'),
          findsOneWidget,
        );

        final import = find.text(tamil ? 'திருத்தக்கூடிய திரையை இறக்குமதி செய்து சேமி' : 'Import and save editable screen');
        expect(import, findsOneWidget);
        if (deviceRace) {
          final dropdown = find.byType(DropdownButton<String>);
          await tester.ensureVisible(dropdown);
          await tester.tap(dropdown);
          await tester.pumpAndSettle();
          await tester.tap(find.text(tamil ? 'டேப்லெட்' : 'TABLET').last);
          await tester.pumpAndSettle();
          expect(import, findsNothing);
          expect(find.textContaining(tamil ? 'முன்னோட்டச் சாதனம் மாறியுள்ளது' : 'Preview device changed'), findsOneWidget);
          expect(operations, ['retrieve', 'import-preview']);
          return;
        }

        controller.change(() {
          controller.draft.name = 'Updated Library';
        });

        final before = jsonEncode(controller.draft.toJson());

        await tester.ensureVisible(import);
        await tester.tap(import);
        await tester.pumpAndSettle();

        expect(operations, ['retrieve', 'import-preview']);
        expect(
          find.textContaining(tamil ? 'வடிவமைப்பு முன்னோட்டத்தை மீண்டும் பெறவும்' : 'Retrieve the design preview again'),
          findsOneWidget,
        );
        expect(import, findsNothing);
        expect(jsonEncode(controller.draft.toJson()), before);
        expect(controller.draft.name, 'Updated Library');
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
    }
  }
}
