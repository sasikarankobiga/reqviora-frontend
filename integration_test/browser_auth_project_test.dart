import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/core/network/session_http_client.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/features/billing/data/billing_repository.dart';
import 'package:reqviora_frontend/features/privacy/data/policy_center_repository.dart';
import 'package:reqviora_frontend/main.dart' as app;
import 'package:reqviora_frontend/app/reqviora_app.dart';

import 'browser_audio_picker_checks.dart';
import 'browser_admin_mfa_checks.dart';
import 'browser_password_reset_checks.dart';
import 'browser_revision_checks.dart';
import 'browser_simulated_payment_checks.dart';
import 'browser_source_checks.dart';
import 'browser_voice_review.dart';
import 'builder_workflow_test.dart';
import 'studio_recovery_coordination.dart';

const _email = 'browser-smoke@example.test';
const _password = 'IsolatedBrowserFixture123!';

Future<String> _mail(http.Client client, String subject, {String? previousBody, String recipient = _email}) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    final response = await client.get(
      Uri.parse('http://127.0.0.1:8026/api/v1/messages'),
    );
    if (response.statusCode == 200) {
      final messages = (jsonDecode(response.body) as Map)['messages'] as List;
      for (final message in messages.whereType<Map>()) {
        final to = message['To'] as List? ?? [];
        if (message['Subject'] != subject ||
            !to.whereType<Map>().any((entry) => entry['Address'] == recipient)) {
          continue;
        }
        final detail = await client.get(Uri.parse(
          'http://127.0.0.1:8026/api/v1/message/${message['ID']}',
        ));
        if (detail.statusCode == 200) {
          final value = (jsonDecode(detail.body) as Map)['Text'];
          if (value is String &&
              value.trim().isNotEmpty &&
              value.trim() != previousBody) {
            return value.trim();
          }
        }
      }
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('Expected isolated SMTP message was not delivered.');
}

Future<void> _waitFor(WidgetTester tester, Finder finder, {int attempts = 150}) async {
  for (var attempt = 0; attempt < attempts; attempt++) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  throw StateError('Expected browser widget was not rendered: $finder; route: ${appRouter.routeInformationProvider.value.uri.path}; authenticated: ${authSession.authenticated}.');
}

// Keep the real backend fixed-window request limits enabled in isolated CI.
// Separate high-volume journeys by a full minute rather than replaying writes.
Future<void> _freshRequestWindow(WidgetTester tester, String phase) async {
  appRouter.go('/projects');
  await _waitFor(tester, find.text('Create New Project'));
  await tester.pumpAndSettle();
  debugPrint('Isolated browser acceptance: fresh request window for $phase');
  await Future<void>.delayed(const Duration(seconds: 61));
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _waitFor(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pump();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('REQVIORA_PASSWORD_RESET_SMOKE')) {
    registerPasswordResetCheck(_mail, _waitFor, _tap);
    return;
  }
  if (const bool.fromEnvironment('REQVIORA_ADMIN_SMOKE')) {
    registerAdminMfaCheck(_mail, _waitFor, _tap);
    return;
  }
  const builderSuite = bool.fromEnvironment('REQVIORA_BUILDER_SMOKE');
  const paymentSuite = bool.fromEnvironment('REQVIORA_PAYMENT_SMOKE');
  if (!builderSuite && !paymentSuite) {
    registerStudioRecoveryCheck();
    registerAudioPickerChecks();
    registerDocumentPickerChecks();
  }

  testWidgets('Chrome UI: mandatory OTP login and project creation',
      (tester) async {
    await withBrowserErrorDiagnostics(tester, () async {
    expect(const bool.fromEnvironment('REQVIORA_BROWSER_SMOKE'), isTrue);
    expect(apiBaseUrl, 'http://127.0.0.1:5266');
    expect(isLocalDemo, isFalse);

    final api = ApiClient(http.Client(), browserSessions: false);
    final mail = http.Client();
    addTearDown(() {
      mail.close();
      api.dispose();
    });

    // Set up a fresh verified user through real API and captured SMTP.
    // This does not bypass verification or mandatory login MFA.
    final account = AuthRepository(api);
    final registration = await account.registerAccount(
      _email, _password, 'Browser Smoke',
    );
    expect(registration.verificationEmailSent, isTrue);
    final link = Uri.parse(await _mail(mail, 'Verify your REQVIORA email'));
    final token = link.queryParameters['token'];
    expect(token, isNotNull);
    await account.confirmEmailVerification(token!);

    final startup = Stopwatch()..start();
    await app.main();
    final email = find.byKey(const ValueKey('auth-email'));
    final password = find.byKey(const ValueKey('auth-password'));
    final submit = find.byKey(const ValueKey('auth-submit'));
    await _waitFor(tester, email);
    final startupMs = startup.elapsedMilliseconds;
    await tester.ensureVisible(email);
    await tester.enterText(email, _email);
    if (!builderSuite && !paymentSuite) {
      final passwordEditor = find.descendant(
        of: password,
        matching: find.byType(EditableText),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(tester.widget<EditableText>(passwordEditor).focusNode.hasFocus, isTrue);
    }
    await tester.ensureVisible(password);
    await tester.enterText(password, _password);
    await _tap(tester, submit);

    final otpField = find.byKey(const ValueKey('auth-otp'));
    await _waitFor(tester, otpField);
    expect(authSession.authenticated, isFalse);
    var otp = await _mail(mail, 'REQVIORA login verification');
    expect(RegExp(r'^\d{6}$').hasMatch(otp), isTrue);
    await tester.ensureVisible(otpField);
    if (!builderSuite && !paymentSuite) {
      // A different, well-formed code must not open an authenticated session.
      // Use the isolated mailbox value only to ensure the test code differs.
      final wrongCode = otp == '000000' ? '000001' : '000000';
      await tester.enterText(otpField, wrongCode);
      await _tap(tester, submit);
      await _waitFor(tester, find.byWidgetPredicate((widget) =>
        widget is Text &&
        (widget.data == 'The code could not be verified. Check the code or request a new one.' ||
         widget.data == 'Sign in was unsuccessful. Please check your credentials and account status.'),
      ));
      expect(authSession.authenticated, isFalse);
      expect(authSession.token, isNull);
      expect(find.text('Create New Project'), findsNothing);
      final resend = find.byWidgetPredicate(
        (widget) => widget is TextButton && widget.onPressed != null &&
            widget.child is Text && (widget.child as Text).data == 'Request a new code',
      );
      await _waitFor(tester, resend, attempts: 400);
      await _tap(tester, resend);
      await _waitFor(tester, find.text('A new sign-in code was requested.'));
      otp = await _mail(mail, 'REQVIORA login verification', previousBody: otp);
      expect(RegExp(r'^\d{6}$').hasMatch(otp), isTrue);
      await tester.ensureVisible(otpField);
    }
    await tester.enterText(otpField, otp);
    final dashboard = Stopwatch()..start();
    await _tap(tester, submit);

    final create = find.text('Create New Project');
    await _waitFor(tester, create);
    final dashboardMs = dashboard.elapsedMilliseconds;
    expect(authSession.authenticated, isTrue);
    await _tap(tester, find.byKey(const ValueKey('app-language-switcher')));
    await _tap(tester, find.text('தமிழ்'));
    await _waitFor(tester, find.text('புதிய திட்டத்தை உருவாக்கு'));
    await _tap(tester, find.byKey(const ValueKey('app-language-switcher')));
    await _tap(tester, find.text('English'));
    await _tap(tester, create);
    final name = find.byKey(const ValueKey('v7-project-name'));
    await _waitFor(tester, name);
    await tester.enterText(name, 'Browser CI project');
    await _tap(tester, find.byKey(const ValueKey('v7-create-project')));

    // Require the application to navigate to the real project intake page.
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (!appRouter.routeInformationProvider.value.uri.path.contains('/studio/input') &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 200));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    expect(appRouter.routeInformationProvider.value.uri.path, contains('/studio/input'));
    final id = appRouter.routeInformationProvider.value.uri.pathSegments[1];
    final transport = ApiClient(http.Client(), browserSessions: false);
    addTearDown(transport.dispose);
    final project = await transport.get('/api/projects/$id') as Map;
    expect(project['name'], 'Browser CI project');
    if (paymentSuite) {
      await exerciseSimulatedPayment(tester, id, BillingRepository(transport), _waitFor, _tap);
      return;
    }
    appRouter.go('/account');
    await _tap(tester, find.byKey(const ValueKey('profile-edit')));
    final editName = find.byKey(const ValueKey('profile-edit-name'));
    await _waitFor(tester, editName);
    await tester.enterText(editName, 'Browser Updated Profile');
    await _tap(tester, find.text('Save'));
    await _waitFor(tester, find.text('Browser Updated Profile'));
    final persisted = await AuthRepository(transport).getProfile();
    expect(persisted['displayName'], 'Browser Updated Profile');

    final browser = ApiClient(createSessionHttpClient(), browserSessions: true);
    addTearDown(browser.dispose);
    final user = authSession.browserUserId;
    expect(user, isNotNull);
    final deepLink = '/projects/$id/studio/input';
    authSession.signOut();
    appRouter.go(deepLink);
    await _waitFor(tester, email);
    final restore = Stopwatch()..start();
    await browser.restoreBrowserSession();
    expect(authSession.browserUserId, user);
    await _waitForRoute(tester, deepLink);
    final restoreMs = restore.elapsedMilliseconds;

    if (builderSuite) {
      await exerciseBuilderJourney(tester, transport, id);
      final reviewRoute = '/projects/$id/studio/8';
      authSession.signOut();
      appRouter.go(reviewRoute);
      await _waitFor(tester, email);
      await browser.restoreBrowserSession();
      expect(authSession.browserUserId, user);
      await _waitForRoute(tester, reviewRoute);
      await _waitFor(tester, find.text('Review Summary'));
      await verifyBuilderReadback(transport, id);
    } else {
    await _freshRequestWindow(tester, 'document API and typed source');
    final documentProject = await exerciseDocumentSources(transport, id);
    // Keep the typed-source fixture separate from the Studio intake route,
    // whose initial draft save may still be in flight after route restoration.
    final typedProject = await transport.post('/api/projects', {
      'name': 'Typed source isolation fixture',
      'description': 'Disposable browser source review',
    }) as Map;
    await exerciseTypedSourceReview(
      tester, transport, typedProject['id'] as String, _waitFor, _tap,
    );
    debugPrint('Isolated browser acceptance: typed source review passed');
    await _freshRequestWindow(tester, 'document review');
    await exerciseReviewedDocument(tester, transport, documentProject, _waitFor, _tap);
    debugPrint('Isolated browser acceptance: document review passed');
    await _freshRequestWindow(tester, 'policy and voice review');
    appRouter.go('/policies/external-ai');
    await _waitFor(tester, find.text('External AI Policy'));
    final policies = PolicyCenterRepository(transport);
    final published = (await policies.published()).singleWhere(
      (policy) => policy.key == 'external-ai',
    );
    expect(find.text('Version ${published.version}'), findsOneWidget);
    final accept = find.text('Accept this version');
    final withdraw = find.text('Withdraw external AI consent');
    Future<void> verifyDecision(bool accepted) async {
      final current = (await policies.current()).singleWhere(
        (decision) => PolicyCenterRepository.matches(published, decision),
      );
      expect(current.accepted, accepted);
      expect(current.decidedAt, isNotNull);
    }
    await _tap(tester, accept);
    await _waitFor(tester, withdraw);
    await verifyDecision(true);
    await exerciseVoiceReview(tester, transport, _waitFor, _tap);
    debugPrint('Isolated browser acceptance: voice review passed');
    await _freshRequestWindow(tester, 'approval revisions and export');
    await exerciseApprovedRevisions(tester, transport, browser, _waitFor, _tap);
    debugPrint('Isolated browser acceptance: approval and export passed');
    await _freshRequestWindow(tester, 'privacy and authorization');
    appRouter.go('/policies/external-ai');
    await _waitFor(tester, withdraw);
    await _tap(tester, withdraw);
    await _waitFor(tester, accept);
    await verifyDecision(false);

    appRouter.go('/privacy');
    await _tap(tester, find.text('Request account deletion'));
    final fields = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await _waitFor(tester, fields);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), _password);
    await tester.enterText(fields.at(1), 'DELETE MY ACCOUNT');
    await _tap(tester, find.text('Submit request'));
    await _waitFor(tester, find.text('Pending review'));
    await _tap(tester, find.text('Cancel request'));
    await _tap(tester, find.descendant(
      of: find.byType(AlertDialog), matching: find.text('Cancel request'),
    ));
    await _waitFor(tester, find.text('Cancelled'));
    debugPrint('U07 PASS: published policy version, consent readback, withdrawal and privacy request status');

    appRouter.go('/administration/privacy');
    await _waitFor(tester, find.text('Administrator MFA authorization is required.'));
    expect(find.text('Approve request'), findsNothing);
    appRouter.go('/administration');
    final adminCode = find.byKey(const ValueKey('admin-mfa-code'));
    await _waitFor(tester, adminCode);
    await tester.ensureVisible(adminCode);
    await tester.enterText(adminCode, '123456');
    await _tap(tester, find.byKey(const ValueKey('admin-load')));
    await _waitFor(tester, find.text('You are not authorized to access administration.'));
    expect(find.byKey(const ValueKey('admin-open-mfa-recovery')), findsNothing);
    await expectLater(
      transport.post('/api/security/admin-mfa/recovery/request', {
        'adminEmail': 'admin-smoke@example.test',
      }),
      throwsA(isA<ApiException>().having(
        (error) => error.statusCode, 'HTTP status', 403,
      )),
    );
    expect(authSession.authenticated, isTrue);
    }
    await AuthRepository(browser).logout();
    await _waitFor(tester, email);
    await browser.restoreBrowserSession();
    expect(authSession.authenticated, isFalse);
    IntegrationTestWidgetsFlutterBinding.instance.reportData = {
      'startupToLoginMs': startupMs,
      'otpToProjectsMs': dashboardMs,
      'cookieRestoreToProjectRouteMs': restoreMs,
    };
    });
  }, timeout: const Timeout(Duration(minutes: 16)));
}

Future<void> _waitForRoute(WidgetTester tester, String path) async {
  for (var attempt = 0; attempt < 60; attempt++) {
    await tester.pump(const Duration(milliseconds: 200));
    if (appRouter.routeInformationProvider.value.uri.path == path) return;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  fail('Expected the authenticated browser route to be restored.');
}
