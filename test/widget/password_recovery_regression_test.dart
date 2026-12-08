import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/application/auth_providers.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/features/auth/presentation/account_security_pages.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  const address = 'reset-smoke@example.test';
  const notice = 'If the account exists, a password reset link will be sent.';

  for (final width in [375.0, 768.0, 1024.0, 1440.0]) {
    for (final status in [202, 429, 503]) {
      testWidgets('Forgot password at $width px with HTTP $status', (
        tester,
      ) async {
        var requests = 0;

        final api = ApiClient(
          MockClient((request) async {
            requests++;
            expect(request.method, 'POST');
            expect(request.url.path, '/api/account-security/password/forgot');
            expect(request.headers['Authorization'], isNull);
            expect(jsonDecode(request.body), {'email': address});
            return http.Response('', status);
          }),
          browserSessions: true,
        );

        addTearDown(api.dispose);

        await tester.binding.setSurfaceSize(Size(width, 768));
        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(AuthRepository(api)),
            ],
            child: const MaterialApp(
              home: AccountSecurityPage(action: AccountAction.forgotPassword),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final email = find.byKey(const ValueKey('security-email'));
        final submit = find.byKey(const ValueKey('security-submit'));

        expect(email, findsOneWidget);
        expect(submit, findsOneWidget);

        await tester.ensureVisible(email);
        await tester.enterText(email, address);
        await tester.pumpAndSettle();

        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();

        expect(requests, 1);
        expect(authSession.authenticated, isFalse);

        if (status == 202) {
          expect(find.text(notice), findsOneWidget);
        } else {
          expect(find.text(notice), findsNothing);
        }

        expect(tester.takeException(), isNull);
      });
    }
  }
}
