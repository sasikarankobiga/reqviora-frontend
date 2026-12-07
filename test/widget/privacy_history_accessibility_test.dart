import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/privacy/presentation/privacy_center_widgets.dart';

void main() {
  testWidgets('Empty history has localized navigation and no invalid range', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final pages = <int>[];
    Future<void> render(int offset, int count) async {
      await tester.pumpWidget(
        MaterialApp(
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          locale: const Locale('ta'),
          home: Scaffold(
            body: PrivacyHistoryPager(
              offset: offset,
              count: count,
              pageSize: 25,
              busy: false,
              onPage: pages.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(0, 0);
    expect(find.text('1–0'), findsNothing);
    expect(find.text('முடிவுகள் இல்லை'), findsOneWidget);
    expect(find.byTooltip('முந்தைய பக்கம்'), findsOneWidget);
    expect(find.byTooltip('அடுத்த பக்கம்'), findsOneWidget);
    final previous = find.widgetWithIcon(IconButton, Icons.chevron_left);
    final next = find.widgetWithIcon(IconButton, Icons.chevron_right);
    expect(tester.widget<IconButton>(previous).onPressed, isNull);
    expect(tester.widget<IconButton>(next).onPressed, isNull);

    await render(25, 0);
    expect(find.text('முடிவுகள் இல்லை'), findsOneWidget);
    await tester.tap(previous);
    expect(pages, [0]);

    await render(0, 25);
    expect(find.text('1–25'), findsOneWidget);
    await tester.tap(next);
    expect(pages, [0, 25]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tamil deletion dialog explains the exact confirmation phrase', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: const [Locale('en'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('ta'),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPrivacySecretDialog(context, deletion: true),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('DELETE MY ACCOUNT என உள்ளிடவும்'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
