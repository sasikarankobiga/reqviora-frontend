import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_blueprint_repository.dart';
import 'package:reqviora_frontend/features/billing/data/project_quota_repository.dart';
import 'package:reqviora_frontend/features/workspace/data/approval_export_repository.dart';
import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';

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
    await auth.updateProfile('CI Updated Profile');
    expect((await auth.getProfile())['displayName'], 'CI Updated Profile');
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aP0sAAAAASUVORK5CYII=');
    await auth.uploadProfileImage('first.png', png);
    expect(await auth.getProfileImage(), png);
    await auth.uploadProfileImage('replacement.png', png);
    expect(await auth.getProfileImage(), png);
    await auth.deleteProfileImage();
    await expectLater(auth.getProfileImage(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)));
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
    // Exercise the newest backend contracts with disposable synthetic data.
    final quota = await ProjectQuotaRepository(api).quota();
    expect(quota.count, 1);
    expect(quota.remaining, inInclusiveRange(0, quota.limit));
    final access = await ProjectQuotaRepository(api).access(project.id);
    expect(access.free, isTrue);

    final input = StudioInputRepository(api);
    final fileId = await input.uploadDocument(project.id,
      SourceFile('fixture.txt', Uint8List.fromList(utf8.encode('Learners can read a lesson.'))));
    expect(await input.parseDocument(project.id, fileId), contains('Learners can read a lesson.'));

    final projectPath = '/api/projects/${project.id}';
    final candidate = await api.post('$projectPath/requirements/candidates/manual',
      {'title': 'Read lesson', 'description': 'Learners can read a lesson.'}) as Map;
    final reqId = candidate['id'] as String;
    await api.post('$projectPath/requirements/$reqId/review',
      {'expectedRevision': candidate['revision'], 'decision': 'accept'});
    final mapping = StudioBlueprintRepository(api);
    expect((await mapping.confirmedCandidates(project.id)).any((r) => r.id == reqId), isTrue);
    final currentDraft = await api.get('$projectPath/drafts/current') as Map;
    final envelope = Map<String, dynamic>.from(currentDraft['draft'] as Map);
    envelope['studioV7'] = {
      'targets': ['Web'],
      'screens': [
        {'id': 'home', 'name': 'Lesson', 'features': ['Read lesson'],
          'elements': ['Header'], 'properties': {'Header': {'kind': 'Header'}}},
      ],
      'rules': [],
    };
    final studioSaved = await api.put('$projectPath/drafts/current',
      {'draft': envelope, 'expectedConcurrencyToken': currentDraft['concurrencyToken']}) as Map;
    final mapped = await mapping.mapStudio(project.id, studioSaved['concurrencyToken'] as String,
      [{'screenId': 'home', 'feature': 'Read lesson', 'requirementIds': [reqId]}]);
    final validation = await api.post('$projectPath/blueprints/validate',
      {'expectedConcurrencyToken': mapped['concurrencyToken']}) as Map;
    expect(validation['passed'], isTrue, reason: 'Canonical Blueprint must pass backend validation.');
    final approvals = ApprovalExportRepository(api);
    final approved = await approvals.approve(projectId: project.id,
      expectedConcurrencyToken: mapped['concurrencyToken'] as String,
      validationRunId: validation['id'] as String, explicitlyConfirmed: true);
    final revisionId = (approved['revisionId'] ?? approved['id']) as String;
    final locked = await api.get('$projectPath/drafts/current') as Map;
    expect(locked['approvedRevisionId'], revisionId);
    await expectLater(
      api.put('$projectPath/drafts/current', {
        'draft': {'forbiddenAfterApproval': true},
        'expectedConcurrencyToken': locked['concurrencyToken'],
      }),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
    );
    final unchanged = await api.get('$projectPath/drafts/current') as Map;
    expect(unchanged['approvedRevisionId'], revisionId);
    expect(unchanged['concurrencyToken'], locked['concurrencyToken']);
    expect(unchanged['draft'], locked['draft']);
    final metadata = await approvals.createExport(project.id, revisionId);
    final exportId = (metadata['exportId'] ?? metadata['id']) as String;
    final bytes = await approvals.downloadExport(project.id, exportId);
    expect(bytes, isNotEmpty);
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final manifestFile = archive.files.singleWhere(
      (file) => file.name == 'manifest.json',
    );
    final manifest = jsonDecode(utf8.decode(manifestFile.content)) as Map;
    expect(manifest['format'], 'reqviora.second-brain-manifest');
    expect(manifest['projectId'], project.id);
    expect(manifest['revisionId'], revisionId);
    expect(manifest['approvalStatus'], 'approved');
    final entries = manifest['files'] as List;
    expect(entries.length, manifest['referenceCount']);
    expect(archive.files.length, entries.length + 1);
    for (final entry in entries.cast<Map>()) {
      final file = archive.files.singleWhere(
        (file) => file.name == entry['path'],
      );
      expect(file.size, entry['sizeBytes']);
      expect(sha256.convert(file.content).toString(),
          (entry['sha256'] as String).toLowerCase());
    }
    final repeated = await approvals.createExport(project.id, revisionId);
    expect(repeated['exportId'] ?? repeated['id'], exportId);
    expect(await approvals.downloadExport(project.id, exportId), bytes);
    await auth.logout();
    expect(authSession.authenticated, isFalse);
    await expectLater(
      projects.list(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
  }, skip: !enabled, timeout: const Timeout(Duration(minutes: 5)));
}
