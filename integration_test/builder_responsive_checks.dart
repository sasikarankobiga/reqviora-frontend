import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';

Future<void> exerciseResponsiveBuilder(
  WidgetTester tester,
  String projectId,
  Future<void> Function(WidgetTester, Finder) wait,
  Future<void> Function(WidgetTester, Finder) tap,
) async {
  final previousLocale = appLocale.value;
  tester.view.devicePixelRatio = 1;
  try {
    for (final width in [320.0, 768.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 900);
      for (final tamil in [false, true]) {
        selectAppLocale(Locale(tamil ? 'ta' : 'en'));
        for (var step = 1; step <= 8; step++) {
          final path = '/projects/$projectId/studio/$step';
          appRouter.go(path);
          final heading = find.textContaining(
            tamil ? 'படி $step — ' : 'Step $step — ',
          );
          await wait(tester, heading);
          expect(appRouter.routeInformationProvider.value.uri.path, path);
          final preview = find.byKey(const ValueKey('studio-step-preview'));
          expect(MediaQuery.sizeOf(tester.element(preview)).width, width);
          await tap(tester, preview);
          await wait(
            tester,
            find.text(
              tamil
                  ? 'நேரடி முன்னோட்டம் · படி $step / 8'
                  : 'Live preview · Step $step of 8',
            ),
          );
          await tap(
            tester,
            find.byTooltip(tamil ? 'முன்னோட்டத்தை மூடு' : 'Close preview'),
          );
        }
        debugPrint(
          'Chrome Builder rendered eight steps and previews at $width (${tamil ? 'ta' : 'en'})',
        );
      }
    }
  } finally {
    selectAppLocale(previousLocale);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.pumpAndSettle();
  }
}
