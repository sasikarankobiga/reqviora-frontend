import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/features/privacy/presentation/policy_pages.dart';

void main() {
  testWidgets('signed-out registration opens public policy navigation', (
    tester,
  ) async {
    authSession.signOut();
    await tester.pumpWidget(const ProviderScope(child: ReqvioraApp()));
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
