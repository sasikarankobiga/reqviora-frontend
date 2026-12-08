import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_stepper_v9.dart';

void main() {
  for (final language in ['en', 'ta']) {
    for (var step = 1; step <= 8; step++) {
      testWidgets('Keyboard activates Builder step $step ($language)',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 900);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        const project = 'keyboard-fixture';
        final initialStep = step == 1 ? 8 : 1;
        final draft = StudioDraft()..highestStep = 8;
        final router = GoRouter(
          initialLocation: '/projects/$project/studio/$initialStep',
          routes: [
            GoRoute(
              path: '/projects/:projectId/studio/:step',
              builder: (_, state) => Scaffold(
                body: Align(
                  alignment: Alignment.topCenter,
                  child: StudioStepperV9(
                    projectId: state.pathParameters['projectId']!,
                    step: int.parse(state.pathParameters['step']!),
                    draft: draft,
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('ta')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        final target = find.byKey(ValueKey('studio-step-$step'));
        expect(target, findsOneWidget);
        bool targetHasFocus() {
          final focused = FocusManager.instance.primaryFocus?.context;
          if (focused == null) return false;
          final element = tester.element(target);
          var found = identical(focused, element);
          focused.visitAncestorElements((ancestor) {
            if (identical(ancestor, element)) found = true;
            return !found;
          });
          return found;
        }

        // Use real keyboard traversal, rather than manually focusing or
        // tapping a control. The horizontal strip must expose offscreen steps.
        for (var attempt = 0; attempt < 12 && !targetHasFocus(); attempt++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
        }
        expect(targetHasFocus(), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(router.routeInformationProvider.value.uri.path,
            '/projects/$project/studio/$step');
        final viewport = tester.getRect(find.byType(SingleChildScrollView));
        expect(viewport.contains(tester.getCenter(target)), isTrue);
        expect(draft.highestStep, 8);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
