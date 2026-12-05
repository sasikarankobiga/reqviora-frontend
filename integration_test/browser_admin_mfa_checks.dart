import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/main.dart' as app;

typedef AdminFixtureReadMail =
    Future<String> Function(
      http.Client client,
      String subject, {
      required String recipient,
    });
typedef AdminFixtureInteract =
    Future<void> Function(WidgetTester tester, Finder finder);

String _totp(String setupKey, int period) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  final decoded = <int>[];
  var buffer = 0;
  var bits = 0;
  for (final digit in setupKey.split('')) {
    final index = alphabet.indexOf(digit);
    if (index < 0) throw StateError('Invalid isolated setup key.');
    buffer = (buffer << 5) | index;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      decoded.add(buffer >> bits);
      buffer &= (1 << bits) - 1;
    }
  }
  // Two 32-bit writes keep the RFC 4226 counter portable to JavaScript.
  final counter = ByteData(8)..setUint32(4, period);
  final mac = Hmac(sha1, decoded).convert(counter.buffer.asUint8List()).bytes;
  final offset = mac.last & 15;
  final value =
      ((mac[offset] & 127) << 24) |
      (mac[offset + 1] << 16) |
      (mac[offset + 2] << 8) |
      mac[offset + 3];
  return (value % 1000000).toString().padLeft(6, '0');
}

int _period() => DateTime.now().millisecondsSinceEpoch ~/ 30000;

void registerAdminMfaCheck(
  AdminFixtureReadMail readMail,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap,
) {
  testWidgets('Chrome UI: administrator MFA enrollment and overview', (
    tester,
  ) async {
    expect(const bool.fromEnvironment('REQVIORA_BROWSER_SMOKE'), isTrue);
    expect(apiBaseUrl, 'http://127.0.0.1:5266');
    expect(isLocalDemo, isFalse);
    const address = 'admin-smoke@example.test';
    const password = 'IsolatedAdminFixture123!';
    final mail = http.Client();
    final api = ApiClient(http.Client(), browserSessions: false);
    addTearDown(mail.close);
    addTearDown(api.dispose);
    final repository = AuthRepository(api);
    final registration = await repository.registerAccount(
      address,
      password,
      'Isolated Administrator',
    );
    expect(registration.verificationEmailSent, isTrue);
    final verification = Uri.parse(
      await readMail(mail, 'Verify your REQVIORA email', recipient: address),
    );
    final token = verification.queryParameters['token'];
    if (token == null) throw StateError('Missing verification credential.');
    await repository.confirmEmailVerification(token);

    Finder field(String key) => find.byKey(ValueKey(key));
    Future<void> enter(String key, String value) async {
      final finder = field(key);
      await wait(tester, finder);
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      await tester.enterText(finder, value);
      await tester.pump();
    }

    await app.main();
    await wait(tester, field('auth-email'));
    appRouter.go('/admin-mfa');
    await enter('admin-enrollment-email', address);
    await enter('admin-enrollment-password', password);
    await tap(tester, field('admin-bootstrap-request'));
    final enrollment = Uri.parse(
      await readMail(
        mail,
        'REQVIORA administrator MFA credential',
        recipient: address,
      ),
    );
    if (enrollment.path != '/admin-mfa' ||
        !enrollment.queryParameters.containsKey('token')) {
      throw StateError('Missing administrator enrollment credential.');
    }
    // Visit the email deep link without exposing the token in a finder.
    appRouter.go('/login');
    await wait(tester, field('auth-email'));
    appRouter.go('/admin-mfa?${enrollment.query}');
    await tap(tester, field('admin-provision-request'));
    final qr = field('admin-enrollment-qr');
    await wait(tester, qr);
    expect(field('admin-enrollment-recovery-codes'), findsOneWidget);
    final setupKey =
        tester.widget<SelectableText>(field('admin-enrollment-secret')).data;
    if (setupKey == null) throw StateError('Missing manual setup key.');
    await tap(tester, field('admin-recovery-confirmation'));
    final period = _period();
    final nearby = {
      for (var drift = -2; drift <= 2; drift++) _totp(setupKey, period + drift),
    };
    final incorrect = [
      for (var i = 0; i < 6; i++) '00000$i',
    ].firstWhere((value) => !nearby.contains(value));
    await enter('admin-enrollment-code', incorrect);
    await tap(tester, field('admin-enrollment-verify'));
    await wait(tester, find.textContaining('Verification failed.'));
    expect(authSession.authenticated, isFalse);
    await tester.pumpAndSettle();
    final validCode = _totp(setupKey, _period());
    await enter('admin-enrollment-code', validCode);
    final codeInput = tester.widget<TextField>(field('admin-enrollment-code'));
    expect(codeInput.controller?.text == validCode, isTrue);
    await tap(tester, field('admin-enrollment-verify'));
    await wait(tester, find.text('Administrator MFA verification completed.'));
    expect(qr, findsNothing);
    expect(authSession.authenticated, isFalse);

    await tap(tester, field('admin-enrollment-return'));
    await enter('auth-email', address);
    await enter('auth-password', password);
    await tap(tester, field('auth-submit'));
    await wait(tester, find.text('Authenticator code'));
    expect(authSession.authenticated, isFalse);
    await enter('auth-otp', _totp(setupKey, _period()));
    await tap(tester, field('auth-submit'));
    await wait(tester, find.text('Create New Project'));
    expect(authSession.authenticated, isTrue);

    appRouter.go('/administration');
    await enter('admin-mfa-code', _totp(setupKey, _period()));
    expect(field('admin-open-mfa-recovery'), findsNothing);
    await tap(tester, field('admin-load'));
    final recovery = field('admin-open-mfa-recovery');
    await wait(tester, recovery);
    expect(find.text('Audit events'), findsOneWidget);
    await tap(tester, recovery);
    await wait(tester, field('admin-recovery-email'));
    final submitRecovery = tester.widget<FilledButton>(
      field('admin-recovery-submit'),
    );
    expect(submitRecovery.onPressed, isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
