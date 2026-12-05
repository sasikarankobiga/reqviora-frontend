import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/l10n/app_localizations.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_reconciliation_labels.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_storage_review_labels.dart';

void main() {
  Future<void> render(
    WidgetTester tester,
    String language,
    String Function(BuildContext) label,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        supportedLocales: supportedAppLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(builder: (context) => Text(label(context))),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('Storage candidate is localized', (tester) async {
    await render(tester, 'ta', (c) => storageState(c, 'candidate'));
    expect(find.text('ஆய்வுக்குரிய பொருள்'), findsOneWidget);
  });

  testWidgets('Storage quarantine is localized', (tester) async {
    await render(tester, 'ta', (c) => storageState(c, 'quarantined'));
    expect(find.text('தனிமைப்படுத்தப்பட்டது'), findsOneWidget);
  });

  testWidgets('Storage review eligibility is localized', (tester) async {
    await render(tester, 'ta', (c) => storageState(c, 'review_eligible'));
    expect(find.text('மதிப்பாய்வுக்குத் தகுதியானது'), findsOneWidget);
  });

  testWidgets('Unknown storage state remains visible', (tester) async {
    await render(tester, 'ta', (c) => storageState(c, 'future_state'));
    expect(find.text('future state'), findsOneWidget);
  });

  testWidgets('English storage state remains available', (tester) async {
    await render(tester, 'en', (c) => storageState(c, 'quarantined'));
    expect(find.text('Quarantined'), findsOneWidget);
  });

  testWidgets('Storage false value is translated accurately', (tester) async {
    await render(tester, 'ta', (c) => storageBoolean(c, false));
    expect(find.text('இல்லை'), findsOneWidget);
  });

  testWidgets('Storage true value is translated accurately', (tester) async {
    await render(tester, 'ta', (c) => storageBoolean(c, true));
    expect(find.text('ஆம்'), findsOneWidget);
  });

  testWidgets('Restore entitlement action is localized', (tester) async {
    await render(
      tester,
      'ta',
      (c) => reconciliationCode(c, 'restore_missing_entitlement'),
    );
    expect(find.text('விடுபட்ட திட்ட உரிமையை மீட்டமை'), findsOneWidget);
  });

  testWidgets('Revoke entitlement action is localized', (tester) async {
    await render(
      tester,
      'ta',
      (c) => reconciliationCode(c, 'revoke_reversed_entitlement'),
    );
    expect(
      find.text('திரும்பப்பெறப்பட்ட கட்டணத்தின் உரிமையை ரத்து செய்'),
      findsOneWidget,
    );
  });

  testWidgets('Multiple reconciliation findings are localized', (tester) async {
    await render(
      tester,
      'ta',
      (c) => reconciliationFindings(c, ['pending_payment', 'pending_refund']),
    );
    expect(
      find.text('நிலுவைக் கட்டணம், நிலுவைப் பணத்திருப்பல்'),
      findsOneWidget,
    );
  });

  testWidgets('Unknown reconciliation code remains visible', (tester) async {
    await render(tester, 'ta', (c) => reconciliationCode(c, 'future_finding'));
    expect(find.text('future finding'), findsOneWidget);
  });

  const paymentStatuses = <String, String>{
    'Pending': 'நிலுவையில்',
    'Processing': 'செயலாக்கத்தில்',
    'Succeeded': 'வெற்றி',
    'Failed': 'தோல்வி',
    'Cancelled': 'ரத்து செய்யப்பட்டது',
    'Refunded': 'பணம் திருப்பப்பட்டது',
    'Disputed': 'கட்டணத் தகராறு',
    'ChargedBack': 'கட்டணம் திரும்பப்பெறப்பட்டது',
  };

  for (final entry in paymentStatuses.entries) {
    testWidgets('Payment status localization: ${entry.key}', (tester) async {
      await render(tester, 'ta', (c) => reconciliationStatus(c, entry.key));
      expect(find.text(entry.value), findsOneWidget);
    });
  }

  testWidgets('English payment status remains unchanged', (tester) async {
    await render(tester, 'en', (c) => reconciliationStatus(c, 'Succeeded'));
    expect(find.text('Succeeded'), findsOneWidget);
  });

  testWidgets('Unknown payment status remains visible', (tester) async {
    await render(tester, 'ta', (c) => reconciliationStatus(c, 'FutureStatus'));
    expect(find.text('FutureStatus'), findsOneWidget);
  });

  const remainingStorageStates = <String, String>{
    'referenced': 'பயன்பாட்டில் உள்ளது',
    'protected_recent': 'சமீபத்தில் மாற்றப்பட்டது — பாதுகாக்கப்பட்டுள்ளது',
    'incomplete_inventory': 'முழுமையற்ற பொருள் பட்டியல்',
  };

  for (final entry in remainingStorageStates.entries) {
    testWidgets('Storage state localization: ${entry.key}', (tester) async {
      await render(tester, 'ta', (c) => storageState(c, entry.key));
      expect(find.text(entry.value), findsOneWidget);
    });
  }
}
