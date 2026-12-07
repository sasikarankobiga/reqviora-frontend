import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/privacy/presentation/policy_pages.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';

void main() {
  testWidgets('signed-out registration opens public policy navigation', (
    tester,
  ) async {
    authSession.signOut();
    final api = ApiClient(
      MockClient((request) async {
        expect(request.url.path, '/api/policies');
        expect(request.headers['Authorization'], isNull);
        return http.Response('[]', 200);
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const ReqvioraApp(),
      ),
    );
    appRouter.go('/register');
    await tester.pumpAndSettle();
    final policies = find.text('Privacy and policies');
    await tester.ensureVisible(policies);
    await tester.tap(policies);
    await tester.pumpAndSettle();

    expect(find.text('No policies have been published yet.'), findsOneWidget);
    expect(authSession.authenticated, isFalse);

    appRouter.go('/policies/privacy');
    await tester.pumpAndSettle();
    expect(find.text('This policy is unavailable.'), findsOneWidget);

    appRouter.go('/account');
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets(
    'records the displayed version and shows server decision history',
    (tester) async {
      authSession.signIn('test-session');
      addTearDown(authSession.signOut);
      final identity = {
        'key': 'external-ai',
        'version': '2',
        'sha256': 'a' * 64,
      };
      var accepted = false;
      var decisions = 0;
      Map<String, dynamic> receipt() => {
        ...identity,
        'accepted': accepted,
        'decidedAt': decisions == 0 ? null : '2026-12-04T01:00:00Z',
      };
      final api = ApiClient(
        MockClient((request) async {
          final path = request.url.path;
          Object data;
          if (path == '/api/policies') {
            data = [
              {...identity, 'text': 'Published provider policy.'},
            ];
          } else if (path == '/api/policies/me' && request.method == 'POST') {
            final decision = jsonDecode(request.body) as Map<String, dynamic>;
            expect(decision, {...identity, 'accepted': !accepted});
            accepted = !accepted;
            decisions++;
            data = receipt();
          } else {
            expect(path, anyOf('/api/policies/me', '/api/policies/me/history'));
            data = [receipt()];
          }
          return http.Response(jsonEncode(data), 200);
        }),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: const ReqvioraApp(),
        ),
      );
      appRouter.go('/policies/external-ai');
      await tester.pumpAndSettle();
      expect(find.text('Published provider policy.'), findsOneWidget);
      expect(decisions, 0);
      await tester.tap(find.text('Accept this version'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Withdraw external AI consent'));
      await tester.pumpAndSettle();
      expect(decisions, 2);
      appRouter.go('/policies');
      await tester.pumpAndSettle();
      await tester.tap(find.text('View decision history'));
      await tester.pumpAndSettle();
      expect(find.text('External AI Policy · 2'), findsOneWidget);
      expect(find.textContaining('Withdrawn'), findsOneWidget);
    },
  );

  testWidgets(
    'published policy is displayed as plain text with version metadata',
    (tester) async {
      const policy = PublishedPolicy(
        id: 'sample',
        title: 'Sample policy',
        version: '1.2',
        effectiveDate: '2027-01-01',
        body: '<b>Literal policy text</b>',
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: PolicyCenterPage(policyId: 'sample', policies: [policy]),
        ),
      );
      expect(find.text('Sample policy'), findsOneWidget);
      expect(find.text('Version 1.2'), findsOneWidget);
      expect(find.text('Effective date 2027-01-01'), findsOneWidget);
      expect(find.text(policy.body), findsOneWidget);
    },
  );
}
