import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_reconciliation_page.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final language in ['en', 'ta']) {
    for (final denied in [false, true]) {
      testWidgets('Reconciliation localization: $language denied=$denied', (
        tester,
      ) async {
        authSession.signIn('reconciliation-test-account');

        await tester.binding.setSurfaceSize(const Size(1440, 1000));

        addTearDown(() => tester.binding.setSurfaceSize(null));

        var calls = 0;

        final api = ApiClient(
          MockClient((request) async {
            calls++;

            expect(request.method, 'GET');
            expect(request.url.path, '/api/admin/billing/reconciliation');

            return http.Response(
              denied ? '{}' : '[]',
              denied ? 403 : 200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

        addTearDown(api.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(api)],
            child: MaterialApp(
              locale: Locale(language),
              supportedLocales: supportedAppLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const AdminReconciliationPage(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final tamil = language == 'ta';

        expect(
          find.text(
            tamil ? 'கட்டணக் கணக்கு ஒப்பாய்வு' : 'Billing reconciliation',
          ),
          findsOneWidget,
        );

        expect(
          find.text(
            tamil ? 'பழைய பதிவுகள் — பார்வைக்கு மட்டும்' : 'Legacy read-only',
          ),
          findsOneWidget,
        );

        expect(
          find.text(
            tamil
                ? 'தற்போதைய பின்தள அறிக்கை அனுமதிக்கும் செயல்கள் மட்டுமே கிடைக்கும். பழைய பதிவுகள் மதிப்பாய்வுக்கு மட்டுமே.'
                : 'Only actions returned by the current server report are available. Legacy records are always review-only.',
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.text(tamil ? 'அறிக்கைகளை ஏற்று' : 'Load reports'),
        );

        await tester.pumpAndSettle();

        if (denied) {
          expect(
            find.text(
              tamil
                  ? 'நிர்வாகி MFA அங்கீகாரம் அவசியம்.'
                  : 'Administrator MFA authorization is required.',
            ),
            findsOneWidget,
          );
        } else {
          expect(
            find.text(
              tamil
                  ? 'ஒப்பாய்வு அறிக்கைகள் ஏற்றப்படவில்லை.'
                  : 'No reconciliation reports loaded.',
            ),
            findsOneWidget,
          );
        }

        expect(calls, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
