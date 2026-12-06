import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/core/network/session_http_client.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/features/billing/data/billing_repository.dart';
import 'package:reqviora_frontend/features/privacy/data/policy_center_repository.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';
import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:reqviora_frontend/main.dart' as app;

typedef AdminFixtureReadMail =
    Future<String> Function(
      http.Client client,
      String subject, {
      required String recipient,
      String? previousBody,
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
  testWidgets(
    'Chrome UI: administrator enrollment and supervised MFA recovery',
    (tester) async {
      expect(const bool.fromEnvironment('REQVIORA_BROWSER_SMOKE'), isTrue);
      expect(apiBaseUrl, 'http://127.0.0.1:5266');
      expect(isLocalDemo, isFalse);
      const supervisor = 'admin-smoke@example.test';
      const target = 'admin-recovery-smoke@example.test';
      const password = 'IsolatedAdminFixture123!';
      const credentialSubject = 'REQVIORA administrator MFA credential';
      final mail = http.Client();
      final api = ApiClient(http.Client(), browserSessions: false);
      final browser = ApiClient(
        createSessionHttpClient(),
        browserSessions: true,
      );
      addTearDown(mail.close);
      addTearDown(api.dispose);
      addTearDown(browser.dispose);
      final repository = AuthRepository(api);
      final browserRepository = AuthRepository(browser);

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

      Uri enrollmentLink(String body) {
        final link = Uri.tryParse(body);
        if (link == null ||
            link.scheme != 'http' ||
            link.host != '127.0.0.1' ||
            link.port != 3011 ||
            link.path != '/admin-mfa' ||
            !link.queryParameters.containsKey('token')) {
          throw StateError('Invalid administrator enrollment email link.');
        }
        return link;
      }

      Future<String> enroll(Uri link, {bool checkWrongCode = false}) async {
        appRouter.go('/login');
        await wait(tester, field('auth-email'));
        appRouter.go('/admin-mfa?${link.query}');
        await tap(tester, field('admin-provision-request'));
        final qr = field('admin-enrollment-qr');
        await wait(tester, qr);
        expect(field('admin-enrollment-recovery-codes'), findsOneWidget);
        final setupKey =
            tester
                .widget<SelectableText>(field('admin-enrollment-secret'))
                .data;
        if (setupKey == null) throw StateError('Missing manual setup key.');
        await tap(tester, field('admin-recovery-confirmation'));
        if (checkWrongCode) {
          final period = _period();
          final nearby = {
            for (var drift = -2; drift <= 2; drift++)
              _totp(setupKey, period + drift),
          };
          final incorrect = [
            for (var i = 0; i < 6; i++) '00000$i',
          ].firstWhere((value) => !nearby.contains(value));
          await enter('admin-enrollment-code', incorrect);
          await tap(tester, field('admin-enrollment-verify'));
          await wait(tester, find.textContaining('Verification failed.'));
          expect(authSession.authenticated, isFalse);
          await tester.pumpAndSettle();
        }
        final validCode = _totp(setupKey, _period());
        await enter('admin-enrollment-code', validCode);
        final codeInput = tester.widget<TextField>(
          field('admin-enrollment-code'),
        );
        expect(codeInput.controller?.text == validCode, isTrue);
        await tap(tester, field('admin-enrollment-verify'));
        await wait(
          tester,
          find.text('Administrator MFA verification completed.'),
        );
        expect(qr, findsNothing);
        expect(authSession.authenticated, isFalse);
        await tap(tester, field('admin-enrollment-return'));
        return setupKey;
      }

      Future<String> bootstrap(String address) async {
        final registration = await repository.registerAccount(
          address,
          password,
          'Isolated Administrator',
        );
        expect(registration.verificationEmailSent, isTrue);
        final verification = Uri.parse(
          await readMail(
            mail,
            'Verify your REQVIORA email',
            recipient: address,
          ),
        );
        final token = verification.queryParameters['token'];
        if (token == null) throw StateError('Missing verification credential.');
        await repository.confirmEmailVerification(token);
        appRouter.go('/admin-mfa');
        await enter('admin-enrollment-email', address);
        await enter('admin-enrollment-password', password);
        await tap(tester, field('admin-bootstrap-request'));
        return readMail(mail, credentialSubject, recipient: address);
      }

      Future<void> signIn(String address, String setupKey) async {
        await enter('auth-email', address);
        await enter('auth-password', password);
        await tap(tester, field('auth-submit'));
        await wait(tester, find.text('Authenticator code'));
        expect(authSession.authenticated, isFalse);
        await enter('auth-otp', _totp(setupKey, _period()));
        await tap(tester, field('auth-submit'));
        await wait(tester, find.text('Create New Project'));
        expect(authSession.authenticated, isTrue);
      }

      await app.main();
      await wait(tester, field('auth-email'));
      final supervisorKey = await enroll(
        enrollmentLink(await bootstrap(supervisor)),
        checkWrongCode: true,
      );

      // Anonymous setup requests share a backend budget of 10 per minute.
      // Let it renew between fixtures without changing the enforcement policy.
      await Future<void>.delayed(const Duration(minutes: 1));
      final originalEmail = await bootstrap(target);
      final originalKey = await enroll(enrollmentLink(originalEmail));
      await signIn(supervisor, supervisorKey);
      final supervisorId = authSession.browserUserId;
      expect(supervisorId, isNotNull);

      appRouter.go('/administration');
      await enter('admin-mfa-code', _totp(supervisorKey, _period()));
      expect(field('admin-open-mfa-recovery'), findsNothing);
      await tap(tester, field('admin-load'));
      final recovery = field('admin-open-mfa-recovery');
      await wait(tester, recovery);
      expect(find.text('Audit Events'), findsOneWidget);
      await tap(tester, recovery);
      await enter('admin-recovery-email', target);
      final submit = field('admin-recovery-submit');
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tap(tester, field('admin-recovery-confirm'));
      await tap(tester, submit);
      await wait(tester, field('admin-recovery-success'));
      final recoveryEmail = await readMail(
        mail,
        credentialSubject,
        recipient: target,
        previousBody: originalEmail,
      );
      final link = enrollmentLink(recoveryEmail);

      await Future<void>.delayed(const Duration(minutes: 1));
      await browserRepository.logout();
      await wait(tester, field('auth-email'));
      final newKey = await enroll(link);
      expect(newKey != originalKey, isTrue);

      // The consumed email credential cannot provision another authenticator.
      final replay = await mail.post(
        Uri.parse('$apiBaseUrl/api/security/admin-mfa/provision'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': link.queryParameters['token']}),
      );
      expect(replay.statusCode, 400);

      await signIn(target, newKey);
      final targetId = authSession.browserUserId;
      expect(targetId, isNotNull);
      expect(targetId != supervisorId, isTrue);

      final seededProject =
          await api.post('/api/projects', {
                'name': 'Isolated admin billing project',
                'description': 'Disposable simulated billing fixture',
              })
              as Map;
      final projectId = seededProject['id'] as String;
      final billing = BillingRepository(api);
      final declined = await billing.simulate(
        projectId,
        const Uuid().v4(),
        'declined',
      );
      final cancelled = await billing.simulate(
        projectId,
        const Uuid().v4(),
        'cancelled',
      );
      final payment = await billing.simulate(
        projectId,
        const Uuid().v4(),
        'approved',
      );
      appRouter.go('/administration/billing');
      await enter('admin-billing-code', _totp(newKey, _period()));
      await tap(tester, field('admin-billing-load'));
      for (final (attempt, status) in [
        (declined, 'Failed'),
        (cancelled, 'Cancelled'),
        (payment, 'Succeeded'),
      ]) {
        final reference = find.textContaining(
          'Simulated · ${attempt.reference}',
        );
        await wait(tester, reference);
        final tile = find.ancestor(
          of: reference,
          matching: find.byType(ListTile),
        );
        expect(
          find.descendant(of: tile, matching: find.text('12.99 USD · $status')),
          findsOneWidget,
        );
      }
      final search = field('billing-current-page-search');
      await tester.ensureVisible(search);
      await tester.enterText(search, declined.reference);
      await tester.pump();
      expect(
        find.textContaining('Simulated · ${payment.reference}'),
        findsNothing,
      );
      expect(
        find.textContaining('Simulated · ${declined.reference}'),
        findsOneWidget,
      );

      appRouter.go('/administration/reconciliation');
      await tap(tester, find.text('Legacy read-only'));
      await tap(tester, find.text('Load reports'));
      await wait(tester, find.textContaining(payment.reference));
      final report = find.ancestor(
        of: find.textContaining(payment.reference),
        matching: find.byType(Card),
      );
      expect(
        find.descendant(
          of: report,
          matching: find.text('Read-only legacy evidence'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: report, matching: find.byType(FilledButton)),
        findsNothing,
      );

      final policy = PolicyCenterRepository(api);
      final external = (await policy.published()).singleWhere(
        (entry) => entry.key == 'external-ai',
      );
      await policy.decide(external, true);
      const phrase = 'Members need to sign in';
      await api.post(
        '/api/projects/$projectId/input-intelligence/requirements/extract',
        {
          'languageCode': 'en',
          'inputText': phrase,
          'consentGranted': true,
          'evidence': [
            {'sourceId': 'SRC-INPUT', 'locator': 'line 1', 'quote': phrase},
          ],
        },
      );
      await StudioInputRepository(api).uploadDocument(
        projectId,
        SourceFile(
          'inventory-fixture.txt',
          Uint8List.fromList(utf8.encode('Isolated inventory evidence.')),
        ),
      );

      appRouter.go('/administration/ai-usage');
      await tap(tester, find.text('Load'));
      await wait(tester, find.text('Provider and operation summary'));
      await wait(
        tester,
        find.textContaining('Reported tokens: 31 (1 attempts)'),
      );

      appRouter.go('/administration/storage-review');
      await tap(tester, find.text('Start inspection'));
      await wait(tester, find.text('Deletion enabled: No'));
      expect(find.text('Quarantine recorded: No'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SelectableText &&
              (widget.data?.startsWith('Object: ') ?? false),
        ),
        findsWidgets,
      );

      appRouter.go('/administration/privacy');
      await wait(tester, find.text('No pending deletion requests.'));
      expect(find.text('Approve request'), findsNothing);

      await browserRepository.logout();
      await wait(tester, field('auth-email'));
    },
    timeout: const Timeout(Duration(minutes: 7)),
  );
}
