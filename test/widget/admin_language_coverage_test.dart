import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/l10n/app_localizations.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_ai_usage_page.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_storage_review_page.dart';

void main() {
  Future<void> openPage(WidgetTester tester, Widget page, Locale locale) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: locale,
          supportedLocales: supportedAppLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: page,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('AI usage renders Tamil headings and controls', (tester) async {
    await openPage(tester, const AdminAiUsagePage(), const Locale('ta'));

    expect(find.text('நிர்வாக AI பயன்பாடு'), findsOneWidget);
    expect(find.text('ஏற்று'), findsOneWidget);
    expect(find.text('30 நாட்கள்'), findsOneWidget);
    expect(find.text('Administrator AI usage'), findsNothing);
  });

  testWidgets('AI usage restores English labels', (tester) async {
    await openPage(tester, const AdminAiUsagePage(), const Locale('en'));

    expect(find.text('Administrator AI usage'), findsOneWidget);
    expect(find.text('Load'), findsOneWidget);
    expect(find.text('30 days'), findsOneWidget);
  });

  testWidgets('Storage review renders Tamil inspection controls', (
    tester,
  ) async {
    await openPage(tester, const AdminStorageReviewPage(), const Locale('ta'));

    expect(find.text('தனிப்பட்ட சேமிப்பக மதிப்பாய்வு'), findsOneWidget);

    expect(find.text('ஆய்வைத் தொடங்கு'), findsOneWidget);

    expect(
      find.text('தர்க்கரீதியான தனிமைப்படுத்தலைப் பதிவு செய்'),
      findsOneWidget,
    );
  });

  testWidgets('Storage review preserves English controls', (tester) async {
    await openPage(tester, const AdminStorageReviewPage(), const Locale('en'));

    expect(find.text('Private storage review'), findsOneWidget);
    expect(find.text('Start inspection'), findsOneWidget);
    expect(find.text('Record logical quarantine'), findsOneWidget);
  });
}
