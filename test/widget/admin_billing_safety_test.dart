import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_billing_page.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';

const paymentId = '11111111-1111-4111-8111-111111111111';

Map<String, Object?> refund(String status) => {
  'paymentId': paymentId,
  'reason': 'service_issue',
  'status': status,
  'requestedAt': '2026-11-21T10:00:00Z',
  'reviewedAt': status == 'requested'
      ? null
      : '2026-11-22T10:00:00Z',
  'sandbox': true,
  'refundExecuted': false,
};

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  for (final scenario in [
    'cancel',
    'success',
    'malformed-response',
    'stale-session',
  ]) {
    testWidgets('Admin billing safety: $scenario', (tester) async {
      await tester.binding.setSurfaceSize(
        const Size(1440, 1000),
      );

      addTearDown(
        () => tester.binding.setSurfaceSize(null),
      );

      authSession.signIn('billing-test-account');

      var reviews = 0;
      var loads = 0;
      var status = 'requested';

      final api = ApiClient(
        MockClient((request) async {
          if (request.url.path.endsWith('/refunds')) {
            loads++;

            return http.Response(
              jsonEncode({
                'page': 1,
                'pageSize': 20,
                'total': 1,
                'items': [refund(status)],
              }),
              200,
            );
          }

          reviews++;

          expect(jsonDecode(request.body), {
            'code': '123456',
            'decision': 'reviewed',
          });

          if (scenario == 'malformed-response') {
            return http.Response('{}', 200);
          }

          status = 'reviewed';

          return http.Response(
            jsonEncode(refund(status)),
            200,
          );
        }),
      );

      addTearDown(api.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(api),
          ],
          child: const MaterialApp(
            home: AdminBillingPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Refund reviews'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(
          const ValueKey('admin-billing-code'),
        ),
        '123456',
      );

      await tester.tap(
        find.byKey(
          const ValueKey('admin-billing-load'),
        ),
      );

      await tester.pumpAndSettle();

      expect(loads, 1);

      final review = find.text('Record reviewed');

      await tester.ensureVisible(review);
      await tester.tap(review);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      final confirm = find.widgetWithText(
        FilledButton,
        'Confirm',
      );

      final code = find.byKey(
        const ValueKey('billing-dialog-code'),
      );

      expect(
        tester.widget<FilledButton>(confirm).onPressed,
        isNull,
      );

      await tester.enterText(code, '123');
      await tester.pumpAndSettle();

      expect(
        tester.widget<FilledButton>(confirm).onPressed,
        isNull,
      );

      expect(reviews, 0);

      await tester.enterText(code, '123456');
      await tester.pumpAndSettle();

      expect(
        tester.widget<FilledButton>(confirm).onPressed,
        isNotNull,
      );

      if (scenario == 'cancel') {
        await tester.tap(find.text('Cancel'));
      } else {
        if (scenario == 'stale-session') {
          authSession.signOut();
          authSession.signIn('another-billing-account');

          await tester.pumpAndSettle();
        }

        await tester.tap(confirm);
      }

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);

      if (scenario == 'success') {
        expect(reviews, 1);
        expect(loads, 2);

        expect(
          find.textContaining('Refund review recorded'),
          findsOneWidget,
        );

        expect(
          find.textContaining(
            'No financial transfer was initiated.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Record reviewed'),
          findsNothing,
        );
      } else if (scenario == 'malformed-response') {
        expect(reviews, 1);
        expect(loads, 1);

        expect(
          find.text(
            'The server returned incompatible billing data.',
          ),
          findsOneWidget,
        );
      } else {
        expect(reviews, 0);
      }

      expect(tester.takeException(), isNull);
    });
  }
}