import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_review.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'success',
    'failure',
    'stale-session',
  ]) {
    testWidgets('Clipboard safety: $scenario', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      authSession.signIn('clipboard-account-one');

      final projectId = 'clipboard-test-$scenario';
      final controller = studioFor(projectId);

      controller.draft.name = 'Library project';

      final response = Completer<Object?>();
      final copiedTexts = <String>[];

      final messenger =
          TestDefaultBinaryMessengerBinding
              .instance.defaultBinaryMessenger;

      messenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final arguments = call.arguments as Map;
            copiedTexts.add(arguments['text'] as String);

            if (scenario == 'failure') {
              throw PlatformException(code: 'clipboard-denied');
            }

            if (scenario == 'stale-session') {
              return response.future;
            }
          }
          return null;
        },
      );

      addTearDown(() {
        messenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: StudioReviewPage(
                  projectId: projectId,
                  controller: controller,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final section = find.text('6. Export & share');

      await tester.ensureVisible(section);
      await tester.pumpAndSettle();
      await tester.tap(section);
      await tester.pumpAndSettle();

      final copy = find.text('Copy summary');

      expect(copy, findsOneWidget);

      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pump();

      if (scenario == 'stale-session') {
        authSession.signOut();
        authSession.signIn('clipboard-account-two');

        response.complete(null);
      }

      await tester.pumpAndSettle();

      expect(copiedTexts, hasLength(1));
      expect(copiedTexts.single, contains('Library project'));

      expect(
        find.text('Project summary copied.'),
        scenario == 'success'
            ? findsOneWidget
            : findsNothing,
      );

      expect(
        find.text('Unable to copy the project summary.'),
        scenario == 'failure'
            ? findsOneWidget
            : findsNothing,
      );

      expect(tester.takeException(), isNull);
    });
  }
}