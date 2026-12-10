import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/application/auth_providers.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/features/auth/presentation/auth_page.dart';
import 'package:reqviora_frontend/features/auth/presentation/account_security_pages.dart';

void main() {
  setUp(authSession.signOut);
  tearDown(authSession.signOut);

  Future<void> openPage(
    WidgetTester tester,
    Widget page,
    MockClient client, {
    bool browserSessions = false,
  }) async {
    final api = ApiClient(client, browserSessions: browserSessions);
    addTearDown(api.dispose);

    await tester.binding.setSurfaceSize(const Size(1440, 1100));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(AuthRepository(api)),
        ],
        child: MaterialApp(home: page),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> submitLogin(WidgetTester tester) async {
    final email = find.byKey(const ValueKey('auth-email'));

    final password = find.byKey(const ValueKey('auth-password'));

    final button = find.byKey(const ValueKey('auth-submit'));

    expect(email, findsOneWidget);
    expect(password, findsOneWidget);
    expect(button, findsOneWidget);

    await tester.enterText(email, 'test@example.com');
    await tester.enterText(password, 'TestPassword123');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  String challengeResponse({int attemptsRemaining = 5}) => jsonEncode({
    'code': 'email_otp_required',
    'challengeId': 'd5859ac2-7a39-4f5a-b937-5f1b2b591111',
    'expiresAt':
        DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 5))
            .toIso8601String(),
    'resendAvailableAt':
        DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 1))
            .toIso8601String(),
    'attemptsRemaining': attemptsRemaining,
  });

  testWidgets('Registration delivery failure keeps persisted success state', (
    tester,
  ) async {
    var requests = 0;
    await openPage(
      tester,
      const AuthPage(register: true),
      MockClient((request) async {
        requests++;
        expect(request.url.path, '/api/auth/register');
        return http.Response(
          jsonEncode({
            'userId': 'd5859ac2-7a39-4f5a-b937-5f1b2b591111',
            'email': 'test@example.com',
            'displayName': 'Test User',
            'emailVerified': false,
            'verificationEmailSent': false,
          }),
          201,
        );
      }),
    );

    await tester.enterText(
      find.byKey(const ValueKey('auth-display-name')),
      'Test User',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      'test@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      'StrongPassword123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-confirm-password')),
      'StrongPassword123',
    );
    final submit = find.byKey(const ValueKey('auth-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(requests, 1);
    expect(
      find.textContaining('Account created, but the email service'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(
      find.byKey(const ValueKey('registration-resend-link')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('registration-login-link')),
      findsOneWidget,
    );
    expect(authSession.authenticated, isFalse);
  });

  testWidgets('Server OTP challenge reveals authenticator input', (
    tester,
  ) async {
    var requests = 0;

    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        requests++;

        expect(request.url.path, '/api/auth/login/challenge');

        final body = jsonDecode(request.body) as Map;

        expect(body['email'], 'test@example.com');
        expect(body.containsKey('otpCode'), isFalse);

        return http.Response(challengeResponse(), 202);
      }),
    );

    expect(find.byKey(const ValueKey('auth-otp')), findsNothing);

    await submitLogin(tester);

    expect(requests, 1);

    expect(find.byKey(const ValueKey('auth-otp')), findsOneWidget);

    expect(authSession.authenticated, isFalse);
  });

  testWidgets('Browser OTP problem code reveals email code input', (
    tester,
  ) async {
    var requests = 0;
    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        requests++;
        expect(request.url.path, '/api/auth/login/challenge');
        return http.Response(challengeResponse(), 202);
      }),
      browserSessions: true,
    );
    await submitLogin(tester);
    expect(requests, 1);
    expect(find.byKey(const ValueKey('auth-otp')), findsOneWidget);
    expect(find.text('Email code'), findsOneWidget);
    expect(authSession.authenticated, isFalse);
  });

  testWidgets('Administrator challenge requests an authenticator code', (
    tester,
  ) async {
    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        expect(request.url.path, '/api/auth/login/challenge');
        return http.Response('{"code":"admin_mfa_required"}', 202);
      }),
    );
    await submitLogin(tester);
    expect(find.byKey(const ValueKey('auth-otp')), findsOneWidget);
    expect(find.text('Authenticator code'), findsOneWidget);
    expect(
      find.textContaining('administrator authenticator app'),
      findsOneWidget,
    );
    expect(authSession.authenticated, isFalse);
  });

  testWidgets(
    'Unverified login explains how to recover without opening a session',
    (tester) async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/auth/login/challenge');
        return http.Response('{"code":"email_verification_required"}', 401);
      });
      await openPage(tester, const AuthPage(), client);
      await submitLogin(tester);

      expect(
        find.text(
          'Verify your email before signing in. Check your inbox or request a new verification email.',
        ),
        findsOneWidget,
      );
      expect(find.text('Request email verification'), findsOneWidget);
      expect(find.byKey(const ValueKey('auth-otp')), findsNothing);
      expect(authSession.authenticated, isFalse);
    },
  );

  testWidgets('Administrator sign-in accepts a ten-character recovery code', (
    tester,
  ) async {
    String? submittedCode;
    final client = MockClient((request) async {
      if (request.url.path == '/api/auth/login/challenge') {
        return http.Response('{"code":"admin_mfa_required"}', 202);
      }
      expect(request.url.path, '/api/auth/login');
      submittedCode = (jsonDecode(request.body) as Map)['otpCode'] as String;
      return http.Response('{"code":"invalid_credentials"}', 401);
    });
    await openPage(tester, const AuthPage(), client);
    await submitLogin(tester);

    final recovery = find.byKey(const ValueKey('auth-toggle-recovery-code'));
    await tester.ensureVisible(recovery);
    await tester.tap(recovery);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('auth-otp')),
      '4a9c3f0e1b',
    );
    final submit = find.byKey(const ValueKey('auth-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(submittedCode, '4a9c3f0e1b');
  });

  testWidgets('Invalid credentials do not reveal OTP input', (tester) async {
    var requests = 0;

    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        requests++;

        expect(request.url.path, '/api/auth/login/challenge');

        return http.Response('{"title":"Invalid credentials."}', 401);
      }),
    );

    await submitLogin(tester);

    expect(requests, 1);

    expect(find.byKey(const ValueKey('auth-otp')), findsNothing);

    expect(authSession.authenticated, isFalse);
  });

  testWidgets('OTP challenge cannot create an authenticated session', (
    tester,
  ) async {
    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        expect(request.url.path, '/api/auth/login/challenge');
        return http.Response(challengeResponse(), 202);
      }),
    );

    await submitLogin(tester);

    expect(authSession.authenticated, isFalse);
    expect(authSession.token, isNull);
    expect(authSession.refreshToken, isNull);
  });

  testWidgets('Incorrect browser OTP preserves challenge for a valid retry', (
    tester,
  ) async {
    var requests = 0;
    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        requests++;
        final body = jsonDecode(request.body) as Map;
        if (request.url.path == '/api/auth/login/challenge') {
          expect(body.containsKey('otpCode'), isFalse);
          return http.Response(challengeResponse(), 202);
        }
        expect(request.url.path, '/api/auth/browser/login/challenge/verify');
        expect(body['challengeId'], 'd5859ac2-7a39-4f5a-b937-5f1b2b591111');
        if (body['otpCode'] == '000000') {
          return http.Response('{"code":"login_challenge_invalid"}', 401);
        }
        expect(body['otpCode'], '123456');
        return http.Response(
          jsonEncode({
            'userId': 'd5859ac2-7a39-4f5a-b937-5f1b2b591111',
            'accessToken': 'valid-access',
            'accessTokenExpiresAt':
                DateTime.now()
                    .toUtc()
                    .add(const Duration(hours: 1))
                    .toIso8601String(),
            'csrfToken': 'a' * 64,
          }),
          200,
        );
      }),
      browserSessions: true,
    );
    await submitLogin(tester);
    final otp = find.byKey(const ValueKey('auth-otp'));
    final submit = find.byKey(const ValueKey('auth-submit'));
    await tester.enterText(otp, '000000');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(authSession.authenticated, isFalse);
    expect(find.textContaining('could not be verified'), findsOneWidget);
    await tester.enterText(otp, '123456');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(requests, 3);
    expect(authSession.authenticated, isTrue);
  });

  testWidgets('Expired email OTP challenge returns to signed-out login', (
    tester,
  ) async {
    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        if (request.url.path == '/api/auth/login/challenge') {
          return http.Response(
            jsonEncode({
              'code': 'email_otp_required',
              'challengeId': 'd5859ac2-7a39-4f5a-b937-5f1b2b591111',
              'expiresAt':
                  DateTime.now()
                      .toUtc()
                      .add(const Duration(milliseconds: 100))
                      .toIso8601String(),
              'resendAvailableAt': DateTime.now().toUtc().toIso8601String(),
              'attemptsRemaining': 5,
            }),
            202,
          );
        }
        fail('Expired challenge must not reach verification.');
      }),
    );
    await submitLogin(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    final otp = find.byKey(const ValueKey('auth-otp'));
    await tester.enterText(otp, '123456');
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();
    expect(authSession.authenticated, isFalse);
    expect(find.byKey(const ValueKey('auth-otp')), findsNothing);
    expect(find.textContaining('expired. Sign in again'), findsOneWidget);
  });

  testWidgets('Login honors Retry-After without automatically retrying', (
    tester,
  ) async {
    var requests = 0;
    await openPage(
      tester,
      const AuthPage(),
      MockClient((request) async {
        requests++;
        return http.Response('', 429, headers: {'retry-after': '3'});
      }),
    );
    await submitLogin(tester);
    final submit = find.byKey(const ValueKey('auth-submit'));
    expect(find.textContaining('Too many sign-in requests'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    expect(requests, 1);
    expect(authSession.authenticated, isFalse);
  });

  testWidgets('Public verification resend is anonymous and starts cooldown', (
    tester,
  ) async {
    var requests = 0;

    await openPage(
      tester,
      const AccountSecurityPage(
        action: AccountAction.verifyEmail,
        resendCooldown: Duration(seconds: 30),
      ),
      MockClient((request) async {
        requests++;
        expect(
          request.url.path,
          '/api/account-security/email-verification/resend',
        );
        expect(request.headers['Authorization'], isNull);
        expect(jsonDecode(request.body), {'email': 'test@example.com'});
        return http.Response('', 202);
      }),
    );

    final email = find.byKey(const ValueKey('verification-resend-email'));
    final button = find.byKey(const ValueKey('verification-resend-submit'));

    expect(email, findsOneWidget);
    expect(button, findsOneWidget);

    await tester.enterText(email, 'test@example.com');
    await tester.tap(button);
    await tester.pump();

    expect(requests, 1);
    expect(
      find.textContaining('If an eligible account exists'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(authSession.authenticated, isFalse);
  });

  testWidgets('Public verification resend prevents duplicate submissions', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    var requests = 0;

    await openPage(
      tester,
      const AccountSecurityPage(action: AccountAction.verifyEmail),
      MockClient((_) {
        requests++;
        return response.future;
      }),
    );

    final email = find.byKey(const ValueKey('verification-resend-email'));
    final button = find.byKey(const ValueKey('verification-resend-submit'));
    await tester.enterText(email, 'test@example.com');
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();

    expect(requests, 1);
    response.complete(http.Response('', 202));
    await tester.pump();
  });

  testWidgets('Email confirmation submits token without opening session', (
    tester,
  ) async {
    var requests = 0;

    await openPage(
      tester,
      const AccountSecurityPage(
        action: AccountAction.verifyEmail,
        token: 'test-verification-token',
      ),
      MockClient((request) async {
        requests++;

        expect(
          request.url.path,
          '/api/account-security/email-verification/confirm',
        );

        expect(jsonDecode(request.body)['token'], 'test-verification-token');

        return http.Response('', 204);
      }),
    );

    final button = find.byType(FilledButton);

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(requests, 1);

    expect(find.text('Email address successfully verified.'), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.tap(button);
    await tester.pump();
    expect(requests, 1);

    expect(authSession.authenticated, isFalse);
  });

  testWidgets('Invalid confirmation token shows a safe failure state', (
    tester,
  ) async {
    await openPage(
      tester,
      const AccountSecurityPage(
        action: AccountAction.verifyEmail,
        token: 'expired-token',
      ),
      MockClient(
        (_) async => http.Response(
          '{"title":"The verification token is invalid or expired."}',
          400,
        ),
      ),
    );

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.textContaining('could not be processed'), findsOneWidget);
    expect(find.textContaining('expired-token'), findsNothing);
  });

  testWidgets('Successful password reset closes the form', (tester) async {
    var requests = 0;
    await openPage(
      tester,
      const AccountSecurityPage(
        action: AccountAction.resetPassword,
        token: 'isolated-reset-fixture',
      ),
      MockClient((request) async {
        requests++;
        expect(request.url.path, '/api/account-security/password/reset');
        return http.Response('', 204);
      }),
    );

    for (final key in ['security-password', 'security-confirm-password']) {
      await tester.enterText(find.byKey(ValueKey(key)), 'Replacement123!');
    }
    final submit = find.byKey(const ValueKey('security-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      find.text('Password changed. Sign in using your new password.'),
      findsOneWidget,
    );
    expect(find.byType(TextFormField), findsNothing);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(requests, 1);
    expect(authSession.authenticated, isFalse);
  });

  testWidgets('Password reset without a token is disabled', (tester) async {
    var requests = 0;

    await openPage(
      tester,
      const AccountSecurityPage(action: AccountAction.resetPassword),
      MockClient((request) async {
        requests++;
        return http.Response('', 500);
      }),
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));

    expect(button.onPressed, isNull);
    expect(requests, 0);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('Unauthenticated users cannot start MFA setup', (tester) async {
    var requests = 0;

    await openPage(
      tester,
      const AccountSecurityPage(action: AccountAction.setupMfa),
      MockClient((request) async {
        requests++;
        return http.Response('', 500);
      }),
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));

    expect(button.onPressed, isNull);
    expect(requests, 0);
    expect(authSession.authenticated, isFalse);
  });
}
