import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_privacy_page.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final language in ['en', 'ta']) {
    for (final denied in [false, true]) {
      testWidgets('Privacy localization: $language, denied=$denied', (
        tester,
      ) async {
        authSession.signIn('privacy-test-account');

        var calls = 0;

        final api = ApiClient(
          MockClient((request) async {
            calls++;
            expect(request.method, 'GET');
            expect(request.url.path, '/api/admin/privacy/deletions');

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
              home: const AdminPrivacyPage(),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final tamil = language == 'ta';

        expect(
          find.text(
            tamil
                ? 'தனியுரிமை நீக்க அங்கீகாரங்கள்'
                : 'Privacy deletion approvals',
          ),
          findsOneWidget,
        );

        expect(
          find.text(
            tamil
                ? 'நிலுவையிலுள்ள கணக்கு நீக்கக் கோரிக்கைகள் இல்லை.'
                : 'No pending deletion requests.',
          ),
          findsOneWidget,
        );

        if (denied) {
          expect(
            find.text(
              tamil
                  ? 'நிர்வாகி MFA அங்கீகாரம் அவசியம்.'
                  : 'Administrator MFA authorization is required.',
            ),
            findsOneWidget,
          );
        }

        expect(
          find.text(tamil ? 'நிறுத்திவைப்பை அங்கீகரி' : 'Approve hold'),
          findsNothing,
        );

        expect(calls, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
