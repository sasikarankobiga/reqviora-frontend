import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/billing/data/project_quota_repository.dart';

void main() {
  test('Quota uses authoritative account data and enforcement flag', () async {
    final api = ApiClient(MockClient((request) async {
      expect(request.url.path, '/api/billing/quota');
      return http.Response(jsonEncode({'projectCount': 1, 'freeProjectLimit': 2,
        'freeProjectsRemaining': 1, 'enforcementEnabled': true}), 200);
    }));
    addTearDown(api.dispose);
    final quota = await ProjectQuotaRepository(api).quota();
    expect(quota.remaining, 1);
    expect(quota.enabled, isTrue);
  });
  test('Access distinguishes payment pending using server flags', () async {
    final api = ApiClient(MockClient((request) async {
      expect(request.url.path, '/api/projects/p1/billing/access');
      return http.Response(jsonEncode({'projectId': 'p1', 'free': false, 'paid': false,
        'pending': true, 'paymentRequired': true, 'enforcementEnabled': true}), 200);
    }));
    addTearDown(api.dispose);
    expect(projectAccessLabel(await ProjectQuotaRepository(api).access('p1')), 'Payment pending');
  });
}
