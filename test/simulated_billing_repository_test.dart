import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/billing/data/billing_repository.dart';
import 'package:reqviora_frontend/features/billing/domain/billing_models.dart';

void main() {
  const project = '00000000-0000-4000-8000-000000000010';
  const attempt = '00000000-0000-4000-8000-000000000020';
  test('Invalid simulation inputs never reach the API', () async {
    final api = ApiClient(MockClient((request) async {
      fail('Invalid simulation must not reach the API');
    }));
    addTearDown(api.dispose);
    final repo = BillingRepository(api);
    await expectLater(
      repo.simulate(project, 'invalid', 'approved'),
      throwsArgumentError,
    );
    await expectLater(
      repo.simulate(project, attempt, 'unknown'),
      throwsArgumentError,
    );
  });

  test('Rejects unexpected simulation status and project', () async {
    for (final fields in [
      {'status': 'failed'},
      {'status': 'pending'},
      {'projectId': attempt},
      {'simulated': false},
    ]) {
      final api = ApiClient(
        MockClient((request) async => http.Response(
          jsonEncode({
            'paymentId': attempt,
            'projectId': project,
            'orderReference': attempt.replaceAll('-', ''),
            'amount': 12.99,
            'currency': 'USD',
            'status': 'succeeded',
            'simulated': true,
            ...fields,
          }),
          200,
        )),
      );
      addTearDown(api.dispose);
      await expectLater(
        BillingRepository(api).simulate(project, attempt, 'approved'),
        throwsFormatException,
      );
    }
  });

  test(
    'Checkout sends only the fixture choice and requires a simulated receipt',
    () async {
      final api = ApiClient(
        MockClient((request) async {
          expect(request.method, 'POST');
          expect(
            request.url.path,
            '/api/projects/$project/billing/simulated-checkout',
          );
          expect(jsonDecode(request.body), {
            'attemptId': attempt,
            'testCard': 'approved',
          });
          return http.Response(
            jsonEncode({
              'paymentId': attempt,
              'projectId': project,
              'orderReference': attempt.replaceAll('-', ''),
              'amount': 12.99,
              'currency': 'USD',
              'status': 'succeeded',
              'simulated': true,
            }),
            200,
          );
        }),
      );
      addTearDown(api.dispose);
      final receipt = await BillingRepository(
        api,
      ).simulate(project, attempt, 'approved');
      expect(receipt.status, PaymentStatus.succeeded);
      expect(receipt.amount, 12.99);
    },
  );
}
