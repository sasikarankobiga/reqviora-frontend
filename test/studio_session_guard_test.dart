import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  test('Account switching creates a fresh Studio controller', () {
    authSession.signIn('test-account-one');

    final first = studioFor('shared-project');
    first.change(() => first.draft.name = 'Account One Draft');

    expect(first.draft.name, 'Account One Draft');
    expect(studioFor('shared-project'), same(first));

    authSession.signOut();
    authSession.signIn('test-account-two');

    final second = studioFor('shared-project');

    expect(second, isNot(same(first)));
    expect(second.draft.name, isNot('Account One Draft'));

    first.change(() => first.draft.name = 'Stale edit');

    expect(first.draft.name, 'Account One Draft');
  });

  test('Previous session controller cannot save', () async {
    authSession.signIn('test-account-one');
    final first = studioFor('shared-project');

    authSession.signOut();
    authSession.signIn('test-account-two');

    var requests = 0;
    final api = ApiClient(MockClient((request) async {
      requests++;
      throw StateError('Stale session must not send requests');
    }));
    addTearDown(api.dispose);

    expect(await first.save(api), isFalse);
    expect(requests, 0);
  });
}