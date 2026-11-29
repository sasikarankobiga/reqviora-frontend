import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/billing/presentation/billing_page.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';

void main() {
  testWidgets('Billing polling stops when the account changes during a delay', (
    tester,
  ) async {
    const projectId = '11111111-1111-4111-8111-111111111111';
    const userId = '22222222-2222-4222-8222-222222222222';
    var statusRequests = 0;
    authSession.signIn('first-session');
    addTearDown(authSession.signOut);
    final api = ApiClient(
      MockClient((request) async {
        final data = switch (request.url.path.split('/').last) {
          'members' => [
            {'userId': userId, 'role': 'Owner'},
          ],
          'pricing' => {
            'amountMinor': 100,
            'currency': 'USD',
            'displayAmount': '1.00',
            'gatewayEnabled': false,
            'projectOverride': false,
          },
          'status' => {
            'id': '33333333-3333-4333-8333-333333333333',
            'orderId': 'ORDER-${++statusRequests}',
            'projectId': projectId,
            'requestedBy': userId,
            'amountMinor': 100,
            'currency': 'USD',
            'status': 'Pending',
            'createdAt': '2026-11-29T01:00:00Z',
            'updatedAt': '2026-11-29T01:00:00Z',
            'expiresAt': '2026-11-29T02:00:00Z',
            'entitled': false,
          },
          'history' => {'page': 1, 'pageSize': 50, 'total': 0, 'items': []},
          _ => null,
        };
        return http.Response(jsonEncode(data), data == null ? 404 : 200);
      }),
    );
    addTearDown(api.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const BillingPage(projectId: projectId),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(statusRequests, 1);
    final verify = find.text('Verify with server');
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await tester.pump();
    expect(statusRequests, 2);

    authSession.signIn('replacement-session');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(statusRequests, 2);
    expect(find.text('Session changed. Return to projects.'), findsOneWidget);
  });
}
