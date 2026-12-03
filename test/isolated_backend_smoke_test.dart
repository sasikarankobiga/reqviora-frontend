import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/features/projects/data/http_projects_repository.dart';

const enabled = bool.fromEnvironment('REQVIORA_ISOLATED_SMOKE');

Future<String> mailBody(http.Client client, String subject) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    final response = await client.get(
      Uri.parse('http://127.0.0.1:8025/api/v1/messages'),
    );
    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map;
      for (final message in (body['messages'] as List? ?? [])) {
        if (message is Map && message['Subject'] == subject) {
          final detail = await client.get(
            Uri.parse('http://127.0.0.1:8025/api/v1/message/${message['ID']}'),
          );
          if (detail.statusCode == 200) {
            final value = (jsonDecode(detail.body) as Map)['Text'];
            if (value is String && value.trim().isNotEmpty) return value;
          }
        }
      }
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  throw StateError('Isolated SMTP fixture did not deliver the expected message.');
}

void main() {
  test('Real backend: registration, email confirmation, OTP, project and logout',
      () async {
    // Never execute mutations against an arbitrary or production server.
    expect(apiBaseUrl, 'http://127.0.0.1:5264');
    expect(isLocalDemo, isFalse);
    final transport = http.Client();
    final mail = http.Client();
    final api = ApiClient(transport, browserSessions: false);
    final auth = AuthRepository(api);
    final projects = HttpProjectsRepository(api);
    addTearDown(() {
      authSession.signOut();
      mail.close();
      api.dispose();
    });
    const email = 'isolated-smoke@example.test';
    const password = 'IsolatedFixturePassword123!';
    final registered = await auth.registerAccount(email, password, 'CI Smoke');
    expect(registered.emailVerified, isFalse);
    expect(registered.verificationEmailSent, isTrue);
    final verification = Uri.parse(
      (await mailBody(mail, 'Verify your REQVIORA email')).trim(),
    ).queryParameters['token'];
    if (verification == null || verification.isEmpty) {
      throw StateError('Verification link missing token.');
    }
    await auth.confirmEmailVerification(verification);
    await expectLater(
      auth.signIn(email, password),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    expect(authSession.authenticated, isFalse);
    final otp = (await mailBody(mail, 'REQVIORA login verification')).trim();
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      throw StateError('SMTP fixture did not return a six-digit login code.');
    }
    await auth.signIn(email, password, otpCode: otp);
    expect(authSession.authenticated, isTrue);
    final profile = await auth.getProfile();
    expect(profile['email'], email);
    final project = await projects.create(
      name: 'CI integration project',
      description: 'Synthetic isolated test project',
      category: 'Education',
      designTargets: ['web'],
    );
    expect((await projects.list()).any((item) => item.id == project.id), isTrue);
    final current = await projects.draft(project.id);
    final saved = await projects.saveIdentity(project.id, {
      'expectedVersion': current.version,
      '_expectedIdentity': current.identity,
      'name': 'CI integration project',
      'audience': 'Synthetic learners',
    });
    expect(saved.concurrencyToken, isNotNull);
    expect((await projects.draft(project.id)).identity['audience'],
        'Synthetic learners');
    await auth.logout();
    expect(authSession.authenticated, isFalse);
    await expectLater(
      projects.list(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
  }, skip: !enabled, timeout: const Timeout(Duration(minutes: 3)));
}
