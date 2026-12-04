import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/billing/data/project_quota_repository.dart';

void main() {
  const projectId = '11111111-1111-4111-8111-111111111111';

  setUp(() {
    authSession.signOut();
    authSession.signIn('test-account-a');
  });

  tearDown(authSession.signOut);

  Map<String, dynamic> quotaData(int count, int remaining) => {
    'projectCount': count,
    'freeProjectLimit': 2,
    'freeProjectsRemaining': remaining,
    'enforcementEnabled': true,
  };

  Map<String, dynamic> accessData({
    bool free = false,
    bool paid = false,
    bool pending = false,
    bool required = false,
    bool enabled = true,
  }) => {
    'projectId': projectId,
    'projectNumber': 3,
    'free': free,
    'paid': paid,
    'pending': pending,
    'paymentRequired': required,
    'enforcementEnabled': enabled,
  };

  http.Response response(Map<String, dynamic> data) =>
      http.Response(jsonEncode(data), 200);

  for (final entry in [(0, 2), (1, 1), (2, 0), (3, 0)]) {
    test('Preserves server quota for ${entry.$1} projects', () async {
      final api = ApiClient(MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/billing/quota');
        return response(quotaData(entry.$1, entry.$2));
      }));

      addTearDown(api.dispose);

      final result = await ProjectQuotaRepository(api).quota();

      expect(result.count, entry.$1);
      expect(result.limit, 2);
      expect(result.remaining, entry.$2);
      expect(result.enabled, isTrue);
    });
  }

  final statuses = [
    (accessData(free: true), 'Free project'),
    (accessData(paid: true), 'Paid'),
    (accessData(pending: true, required: true), 'Payment pending'),
    (accessData(required: true), 'Payment required'),
    (accessData(enabled: false), 'Quota enforcement off'),
    (accessData(), 'Access status unavailable'),
  ];

  for (final entry in statuses) {
    test('Access status: ${entry.$2}', () async {
      final api = ApiClient(MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path,
            '/api/projects/$projectId/billing/access');
        return response(entry.$1);
      }));

      addTearDown(api.dispose);

      final result =
          await ProjectQuotaRepository(api).access(projectId);

      expect(projectAccessLabel(result), entry.$2);
    });
  }

  final invalidQuotas = <Map<String, dynamic>>[
    quotaData(-1, 1),
    quotaData(1, -1),
    quotaData(1, 3),
    {...quotaData(1, 1), 'freeProjectLimit': -1},
    {...quotaData(1, 1), 'projectCount': '1'},
    {...quotaData(1, 1), 'enforcementEnabled': 'true'},
  ];

  for (var index = 0; index < invalidQuotas.length; index++) {
    test('Rejects invalid quota response $index', () async {
      final api = ApiClient(MockClient((_) async {
        return response(invalidQuotas[index]);
      }));

      addTearDown(api.dispose);

      await expectLater(
        ProjectQuotaRepository(api).quota(),
        throwsA(isA<FormatException>()),
      );
    });
  }

  test('Rejects access response for another project', () async {
    final api = ApiClient(MockClient((_) async {
      return response({
        ...accessData(paid: true),
        'projectId': 'another-project',
      });
    }));

    addTearDown(api.dispose);

    await expectLater(
      ProjectQuotaRepository(api).access(projectId),
      throwsA(isA<FormatException>()),
    );
  });

  test('Rejects stale quota after account switch', () async {
    final started = Completer<void>();
    final pending = Completer<http.Response>();

    final api = ApiClient(MockClient((_) {
      started.complete();
      return pending.future;
    }));

    addTearDown(api.dispose);

    final result = ProjectQuotaRepository(api).quota();
    final verification = expectLater(result, throwsA(
          isA<ApiException>().having(
            (error) => error.toString(),
            'session change error',
            contains('The authentication session changed.'),
          ),
        ));

    await started.future;

    authSession.signOut();
    authSession.signIn('test-account-b');

    pending.complete(response(quotaData(1, 1)));

    await verification;
  });

  test('Rejects stale project access after account switch', () async {
    final started = Completer<void>();
    final pending = Completer<http.Response>();

    final api = ApiClient(MockClient((_) {
      started.complete();
      return pending.future;
    }));

    addTearDown(api.dispose);

    final result =
        ProjectQuotaRepository(api).access(projectId);

    final verification =
        expectLater(result, throwsA(
          isA<ApiException>().having(
            (error) => error.toString(),
            'session change error',
            contains('The authentication session changed.'),
          ),
        ));

    await started.future;

    authSession.signOut();
    authSession.signIn('test-account-b');

    pending.complete(response(accessData(paid: true)));

    await verification;
  });
}