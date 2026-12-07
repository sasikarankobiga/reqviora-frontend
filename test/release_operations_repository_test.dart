import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/administration/data/repositories/admin_release_repository.dart';
import 'package:reqviora_frontend/features/ai_usage/data/ai_usage_repository.dart';
import 'package:reqviora_frontend/features/privacy/data/privacy_repository.dart';

const userId = '11111111-1111-4111-8111-111111111111';
const projectId = '22222222-2222-4222-8222-222222222222';
const requestId = '33333333-3333-4333-8333-333333333333';
const revision = '44444444-4444-4444-8444-444444444444';
const orderId = '55555555-5555-4555-8555-555555555555';

Map<String, Object?> receipt({
  String kind = 'export',
  String status = 'ready',
}) => {
  'id': requestId,
  'userId': userId,
  'kind': kind,
  'status': status,
  'requestedAt': '2026-12-04T01:00:00Z',
  'updatedAt': '2026-12-04T01:01:00Z',
  'expiresAt': kind == 'export' ? '2026-12-05T01:00:00Z' : null,
  'revision': revision,
  'executionEnabled': false,
};
http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  setUp(() => authSession.signIn('release-test-token'));
  tearDown(authSession.signOut);

  test('reconciliation detail verifies the returned order identity', () async {
    var returnedOrder = orderId;
    final api = ApiClient(
      MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/admin/billing/reconciliation/$orderId');
        return jsonResponse({
          'orderId': returnedOrder,
          'orderNumber': 'ORD-1',
          'projectId': projectId,
          'status': 'Succeeded',
          'amountMinor': 1000,
          'currency': 'LKR',
          'revision': revision,
          'findings': <String>[],
          'availableActions': <String>[],
        });
      }),
    );
    addTearDown(api.dispose);
    final repo = AdminReleaseRepository(api);
    expect((await repo.reconciliationOrder(orderId)).revision, revision);
    returnedOrder = projectId;
    await expectLater(repo.reconciliationOrder(orderId), throwsFormatException);
  });

  test(
    'privacy export is reauthenticated, deduplicated and downloaded without URL credentials',
    () async {
      final api = ApiClient(
        MockClient((request) async {
          expect(request.url.queryParameters.values, isNot(contains('secret')));
          if (request.method == 'POST') {
            expect(jsonDecode(request.body), {'currentPassword': 'secret'});
            return jsonResponse(receipt());
          }
          expect(request.url.path, '/api/privacy/exports/$requestId/download');
          return http.Response.bytes([80, 75, 3, 4], 200);
        }),
      );
      addTearDown(api.dispose);
      final repo = PrivacyRepository(api);
      expect((await repo.requestExport('secret')).executionEnabled, isFalse);
      expect(await repo.download(requestId), [80, 75, 3, 4]);
    },
  );

  test(
    'deletion requires exact confirmation and uses revision for cancellation',
    () async {
      var calls = 0;
      final api = ApiClient(
        MockClient((request) async {
          calls++;
          if (request.url.path.endsWith('/cancel')) {
            expect(jsonDecode(request.body), {'expectedRevision': revision});
            return jsonResponse(receipt(kind: 'deletion', status: 'cancelled'));
          }
          expect(jsonDecode(request.body), {
            'currentPassword': 'secret',
            'confirmation': 'DELETE MY ACCOUNT',
          });
          return jsonResponse(
            receipt(kind: 'deletion', status: 'pending_review'),
          );
        }),
      );
      addTearDown(api.dispose);
      final repo = PrivacyRepository(api);
      expect(
        () => repo.requestDeletion('secret', 'delete'),
        throwsArgumentError,
      );
      final pending = await repo.requestDeletion('secret', 'DELETE MY ACCOUNT');
      expect(pending.canCancel, isTrue);
      expect((await repo.cancel(pending)).status, 'cancelled');
      expect(calls, 2);
    },
  );

  test('project usage preserves nullable tokens and server quota', () async {
    final api = ApiClient(
      MockClient((request) async {
        if (request.url.path.endsWith('/quota')) {
          return jsonResponse({
            'partition': 'account',
            'windowSeconds': 60,
            'apiRequests': 120,
            'aiSubmissions': 9,
            'stitchRequests': 5,
            'rateLimitMode': 'Database',
            'projectTokenLimit': null,
            'remainingProjectTokens': null,
          });
        }
        return jsonResponse({
          'from': '2026-11-04T00:00:00Z',
          'to': '2026-12-04T00:00:00Z',
          'groups': [
            {
              'provider': 'Gemini',
              'operation': 'requirements',
              'attempts': 2,
              'successfulHttpResponses': 1,
              'unresolved': 1,
              'attemptsWithReportedTotal': 0,
              'reportedTotalTokens': null,
            },
          ],
        });
      }),
    );
    addTearDown(api.dispose);
    final result = await AiUsageRepository(api).project(projectId);
    expect(result.$1.groups.single.reportedTotalTokens, isNull);
    expect(result.$2.aiSubmissions, 9);
    expect(result.$2.projectTokenLimit, isNull);
  });

  test(
    'admin reconciliation submits only actions returned by the server',
    () async {
      final report = {
        'orderId': orderId,
        'orderNumber': 'ORD-1',
        'projectId': projectId,
        'status': 'Succeeded',
        'amountMinor': 1000,
        'currency': 'LKR',
        'revision': revision,
        'findings': ['missing_active_entitlement'],
        'availableActions': ['restore_missing_entitlement'],
      };
      final api = ApiClient(
        MockClient((request) async {
          if (request.method == 'GET') return jsonResponse([report]);
          expect(jsonDecode(request.body), {
            'expectedRevision': revision,
            'action': 'restore_missing_entitlement',
          });
          return jsonResponse({'code': 'applied'});
        }),
      );
      addTearDown(api.dispose);
      final repo = AdminReleaseRepository(api);
      final item = (await repo.reconciliation()).single;
      expect(() => repo.apply(item, 'invented_action'), throwsArgumentError);
      expect(await repo.apply(item, 'restore_missing_entitlement'), 'applied');
    },
  );

  test(
    'storage pagination treats cursor and object reference as opaque',
    () async {
      const objectId =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final api = ApiClient(
        MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body, {
            'day': '2026-12-04',
            'recordQuarantine': false,
            'pageSize': 100,
            'cursor': 'opaque+cursor',
          });
          return jsonResponse({
            'inspection': {
              'day': '2026-12-04',
              'scope': 'private',
              'truncated': false,
              'ignored': 0,
              'quarantineRecorded': false,
              'deletionEnabled': false,
              'objects': [
                {
                  'objectId': objectId,
                  'modifiedAt': '2026-12-01T00:00:00Z',
                  'state': 'candidate',
                  'firstObservedAt': null,
                  'reviewDueAt': null,
                },
              ],
            },
            'nextCursor': null,
          });
        }),
      );
      addTearDown(api.dispose);
      final page = await AdminReleaseRepository(
        api,
      ).inspectPage(day: '2026-12-04', cursor: 'opaque+cursor');
      expect(page.inspection.deletionEnabled, isFalse);
      expect(page.inspection.objects.single.objectId, objectId);
    },
  );
}
