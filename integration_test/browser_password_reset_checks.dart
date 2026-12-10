import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/features/auth/domain/auth_error_message.dart';
import 'package:reqviora_frontend/main.dart' as app;

import 'browser_admin_mfa_checks.dart'
    show AdminFixtureInteract, AdminFixtureReadMail;

void registerPasswordResetCheck(
  AdminFixtureReadMail readMail,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap,
) {
  testWidgets('Chrome UI: emailed password reset and mandatory OTP', (
    tester,
  ) async {
    expect(const bool.fromEnvironment('REQVIORA_BROWSER_SMOKE'), isTrue);
    expect(apiBaseUrl, 'http://127.0.0.1:5266');
    expect(isLocalDemo, isFalse);
    const address = 'reset-smoke@example.test';
    const original = 'IsolatedOriginalFixture123!';
    const replacement = 'IsolatedReplacementFixture456!';
    final mail = http.Client();
    final api = ApiClient(http.Client(), browserSessions: false);
    addTearDown(mail.close);
    addTearDown(api.dispose);

    Finder field(String key) => find.byKey(ValueKey(key));

    Future<void> enter(String key, String value) async {
      final input = field(key);
      await wait(tester, input);
      await tester.pumpAndSettle();
      await tester.ensureVisible(input);
      await tester.pumpAndSettle();
      expect(input.hitTestable(), findsOneWidget);
      await tester.enterText(input, value);
      await tester.pumpAndSettle();
      final editable = find.descendant(
        of: input,
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(editable).controller.text == value,
        isTrue,
        reason: 'The account form must retain the entered value.',
      );
    }

    Future<void> openEmailLink(String subject, String path) async {
      final link = Uri.tryParse(
        await readMail(mail, subject, recipient: address),
      );
      if (link == null ||
          link.scheme != 'http' ||
          link.host != '127.0.0.1' ||
          link.port != 3011 ||
          link.path != path ||
          !link.queryParameters.containsKey('token')) {
        throw StateError('Expected an isolated account action link.');
      }
      appRouter.go('$path?${link.query}');
    }

    final registration = await AuthRepository(
      api,
    ).registerAccount(address, original, 'Isolated Password Reset');
    expect(registration.verificationEmailSent, isTrue);
    await app.main();
    await wait(tester, field('auth-email'));

    await enter('auth-email', address);
    await enter('auth-password', original);
    await tap(tester, field('auth-submit'));
    await wait(tester, find.text(emailVerificationRequiredMessage));
    expect(field('auth-otp'), findsNothing);
    expect(authSession.authenticated, isFalse);

    await openEmailLink('Verify your REQVIORA email', '/verify-email');
    await tap(tester, field('security-submit'));
    await wait(tester, find.text('Email address successfully verified.'));
    await tap(tester, find.text('Return to REQVIORA'));
    await tap(tester, find.text('Forgot password?'));
    await enter('security-email', address);
    final recoverySubmit = field('security-submit');
    await tester.ensureVisible(recoverySubmit);
    await tester.pumpAndSettle();
    expect(recoverySubmit.hitTestable(), findsOneWidget);
    expect(tester.widget<FilledButton>(recoverySubmit).onPressed, isNotNull);
    await tap(tester, recoverySubmit);
    await wait(
      tester,
      find.text('If the account exists, a password reset link will be sent.'),
    );

    await openEmailLink('Reset your REQVIORA password', '/reset-password');
    await enter('security-password', replacement);
    await enter('security-confirm-password', replacement);
    await tap(tester, field('security-submit'));
    await wait(
      tester,
      find.text('Password changed. Sign in using your new password.'),
    );
    expect(field('security-password'), findsNothing);
    expect(
      tester.widget<FilledButton>(field('security-submit')).onPressed,
      isNull,
    );
    expect(authSession.authenticated, isFalse);

    await tap(tester, find.text('Return to REQVIORA'));
    await enter('auth-email', address);
    await enter('auth-password', replacement);
    await tap(tester, field('auth-submit'));
    await wait(tester, field('auth-otp'));
    expect(authSession.token == null, isTrue);
    final otp = await readMail(
      mail,
      'REQVIORA login verification',
      recipient: address,
    );
    expect(RegExp(r'^\d{6}$').hasMatch(otp), isTrue);
    await enter('auth-otp', otp);
    await tap(tester, field('auth-submit'));
    await wait(tester, find.text('Create New Project'));
    expect(authSession.authenticated, isTrue);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
