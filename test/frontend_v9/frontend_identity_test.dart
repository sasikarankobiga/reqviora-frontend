import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/frontend_identity/frontend_identity.dart';

void main() {
  test('local account registration requires verification before sign in', () {
    final auth = FrontendIdentity();
    final email = 'new-${DateTime.now().microsecondsSinceEpoch}@example.test';
    expect(auth.register('Product Designer', email, 'strongPassword-2026'), isNull);
    expect(auth.pendingEmail, email);
    expect(auth.signIn(email, 'strongPassword-2026'), contains('Verify'));
    final code = auth.pendingCode;
    expect(code, isNotNull);
    expect(auth.verify(email, code!), isTrue);
    expect(auth.signIn(email, 'strongPassword-2026'), isNull);
    expect(auth.signedIn, isTrue);
    expect(auth.displayName, 'Product Designer');
    auth.signOut();
    expect(auth.signedIn, isFalse);
  });

  test('local login rejects incorrect password', () {
    final auth = FrontendIdentity();
    final email = 'reject-${DateTime.now().microsecondsSinceEpoch}@example.test';
    expect(auth.register('Test Account', email, 'correctPass1234'), isNull);
    expect(auth.signIn(email, 'wrong-password'), contains('Incorrect'));
    expect(auth.signedIn, isFalse);
  });

  test('local account password can be reset with local code', () {
    final auth = FrontendIdentity();
    final email = 'reset-${DateTime.now().microsecondsSinceEpoch}@example.test';
    expect(auth.register('Reset User', email, 'firstPassword12'), isNull);
    expect(auth.verify(email, auth.pendingCode!), isTrue);
    expect(auth.beginReset(email), isTrue);
    expect(auth.resetPassword(email, auth.resetCode!, 'newPassword12'), isTrue);
    expect(auth.signIn(email, 'firstPassword12'), isNotNull);
    expect(auth.signIn(email, 'newPassword12'), isNull);
    auth.signOut();
  });
}
