import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/privacy/data/external_ai_policy_repository.dart';
import 'package:reqviora_frontend/features/privacy/presentation/external_ai_policy_dialog.dart';

void main() {
  testWidgets(
    'AI policy keeps published text and localizes consent and conflicts',
    (tester) async {
      authSession.signIn('localized-policy-fixture');
      addTearDown(authSession.signOut);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 740);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      const identity = {
        'key': 'external-ai',
        'version': 'v1',
        'sha256':
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      };
      const publishedText = 'Published policy content';
      var decisions = 0;
      final api = ApiClient(
        MockClient((request) async {
          if (request.method == 'POST') {
            decisions++;
            expect(jsonDecode(request.body), {...identity, 'accepted': true});
            return http.Response(
              '{"message":"Untranslated provider detail"}',
              409,
            );
          }
          final body =
              request.url.path == '/api/policies'
                  ? {...identity, 'text': publishedText}
                  : {...identity, 'accepted': false};
          return http.Response(jsonEncode([body]), 200);
        }),
      );
      addTearDown(api.dispose);
      final repository = ExternalAiPolicyRepository(api);

      Future<void> render(String language) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('ta')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body: ExternalAiPolicyDialog(repository: repository),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await render('ta');
      expect(find.text('பதிப்பு: v1'), findsOneWidget);
      expect(find.text(publishedText), findsOneWidget);
      final accept = find.widgetWithText(FilledButton, 'கொள்கையை ஏற்கவும்');
      expect(tester.widget<FilledButton>(accept).onPressed, isNull);
      final checkbox = find.byType(CheckboxListTile);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      await tester.tap(accept);
      await tester.pumpAndSettle();
      expect(decisions, 1);
      expect(
        find.text(
          'கொள்கை மாறிவிட்டது. புதிய பதிப்பை மீண்டும் ஏற்றிப் படிக்கவும்.',
        ),
        findsOneWidget,
      );
      expect(find.text('Untranslated provider detail'), findsNothing);

      await render('en');
      expect(
        find.text('The policy changed. Reload and review the new version.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
