import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/privacy/data/external_ai_policy_repository.dart';

const digest = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const document = {'key': 'external-ai', 'version': 'v1', 'text': 'Test policy', 'sha256': digest};
http.Response response(Object body, [int status = 200]) => http.Response(jsonEncode(body), status);

void main() {
  setUp(() => authSession.signIn('test-policy-session'));
  tearDown(authSession.signOut);

  test('Loads exact published policy and submits only explicit decision', () async {
    var accepted = false;
    var writes = 0;
    final api = ApiClient(MockClient((request) async {
      if (request.url.path == '/api/policies') return response([document]);
      final decision = {'key': 'external-ai', 'version': 'v1', 'sha256': digest};
      expect(request.url.path, '/api/policies/me');
      if (request.method == 'POST') {
        writes++;
        final body = jsonDecode(request.body) as Map;
        expect(body, {...decision, 'accepted': !accepted});
        accepted = !accepted;
        return response({...decision, 'accepted': accepted});
      }
      return response([{...decision, 'accepted': accepted}]);
    }));
    addTearDown(api.dispose);
    final repo = ExternalAiPolicyRepository(api);
    final policy = (await repo.load())!;
    expect(policy.text, 'Test policy');
    expect(policy.accepted, false);
    expect(writes, 0);
    final confirmed = await repo.decide(policy, true);
    expect(confirmed.accepted, true);
    expect((await repo.decide(confirmed, false)).accepted, false);
    expect(writes, 2);
  });

  test('Unpublished policy cannot be accepted', () async {
    final api = ApiClient(MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/policies');
      return response([]);
    }));
    addTearDown(api.dispose);
    expect(await ExternalAiPolicyRepository(api).load(), isNull);
  });

  test('Consent error is distinct from a project permission denial', () {
    expect(isExternalAiConsentError(const ApiException(403,
      'Current external AI policy acceptance is required. (HTTP 403)')), true);
    expect(isExternalAiConsentError(const ApiException(403, 'Forbidden')), false);
    expect(isExternalAiConsentError(const ApiException(429, 'Rate limited')), false);
  });
}
