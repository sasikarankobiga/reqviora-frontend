import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/features/billing/data/billing_repository.dart';

import 'browser_admin_mfa_checks.dart' show AdminFixtureInteract;

Future<void> exerciseSimulatedPayment(
  WidgetTester tester,
  String projectId,
  BillingRepository billing,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap,
) async {
  appRouter.go('/projects/$projectId/billing');
  await wait(tester, find.text('Simulated card checkout'));
  final card = find.byKey(const ValueKey('simulation-test-card'));
  final confirm = find.byKey(const ValueKey('simulation-confirm'));
  Future<void> choose(String name) async {
    await wait(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is FilledButton &&
            widget.key == const ValueKey('simulation-confirm') &&
            widget.onPressed != null,
      ),
    );
    await tap(tester, card);
    await tester.pumpAndSettle();
    await tap(tester, find.text(name).last);
    await tester.pumpAndSettle();
    await tap(tester, confirm);
  }

  await choose('Declined test card');
  await wait(tester, find.text('Failed · USD 12.99'));
  expect(find.text('Simulated project entitlement active'), findsNothing);
  await choose('Cancel at checkout');
  await wait(tester, find.text('Cancelled · USD 12.99'));
  await choose('Approved test card');
  await wait(tester, find.text('Simulated project entitlement active'));
  await tap(tester, find.text('View simulated receipt'));
  await wait(tester, find.byKey(const ValueKey('simulation-receipt')));
  final rows = await billing.simulatedHistory(projectId);
  expect(rows, hasLength(3));
  expect(rows.where((row) => row.status.name == 'succeeded'), hasLength(1));
  expect(confirm, findsNothing);
  appRouter.go('/projects');
  await wait(tester, find.text('Create New Project'));
  appRouter.go('/projects/$projectId/billing');
  await wait(tester, find.text('Successful · USD 12.99'));
  expect(find.text('Simulated project entitlement active'), findsOneWidget);
}
