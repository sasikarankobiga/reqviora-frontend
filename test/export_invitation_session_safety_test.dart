import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/data/project_invitations_repository.dart';
import 'package:reqviora_frontend/features/projects/data/project_members_repository.dart';
import 'package:reqviora_frontend/features/workspace/data/approval_export_repository.dart';

const projectId = '11111111-1111-4111-8111-111111111111';
const revisionId = '22222222-2222-4222-8222-222222222222';
const exportId = '33333333-3333-4333-8333-333333333333';
const otherId = '44444444-4444-4444-8444-444444444444';

http.Response response(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

ApiClient client(Future<http.Response> Function(http.Request) handler) {
  final api = ApiClient(MockClient(handler));
  addTearDown(api.dispose);
  return api;
}

Map<String, dynamic> invitation({
  String id = exportId,
  String email = 'person@example.com',
  String role = 'Viewer',
  String status = 'Pending',
}) => {
  'id': id,
  'projectId': projectId,
  'recipientEmail': email,
  'role': role,
  'status': status,
  'createdBy': revisionId,
  'createdAt': '2026-11-27T08:00:00Z',
  'expiresAt': '2026-11-30T08:00:00Z',
  'acceptedBy': null,
  'acceptedAt': null,
  'rejectedBy': null,
  'rejectedAt': null,
  'revokedBy': null,
  'revokedAt': null,
  'supersedesInvitationId': null,
};

void main() {
  tearDown(authSession.signOut);

  test('Export history arriving after logout is rejected', () async {
    authSession.signIn('test-session');

    final started = Completer<void>();
    final pending = Completer<http.Response>();

    final repo = ApprovalExportRepository(
      client((_) {
        started.complete();
        return pending.future;
      }),
    );

    final request = repo.getExports(projectId);
    final assertion = expectLater(
      request,
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );

    await started.future;
    authSession.signOut();

    pending.complete(
      response([
        {'exportId': exportId, 'approvedRevisionId': revisionId},
      ]),
    );

    await assertion;
  });

  test('ZIP arriving after account switch is rejected', () async {
    authSession.signIn('first-session');

    final started = Completer<void>();
    final pending = Completer<http.Response>();

    final repo = ApprovalExportRepository(
      client((_) {
        started.complete();
        return pending.future;
      }),
    );

    final request = repo.downloadExport(projectId, exportId);

    final assertion = expectLater(
      request,
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );

    await started.future;
    authSession.signOut();
    authSession.signIn('second-session');

    pending.complete(
      http.Response.bytes([0x50, 0x4B, 0x03, 0x04, 1, 2, 3], 200),
    );

    await assertion;
  });

  test('Invitation rejects unexpected recipient', () async {
    final repo = ProjectInvitationsRepository(
      client((_) async => response(invitation(email: 'other@example.com'))),
    );

    await expectLater(
      repo.create(
        projectId: projectId,
        recipientEmail: 'person@example.com',
        role: ProjectMemberRole.viewer,
      ),
      throwsFormatException,
    );
  });

  test('Invitation rejects unexpected role', () async {
    final repo = ProjectInvitationsRepository(
      client((_) async => response(invitation(role: 'Editor'))),
    );

    await expectLater(
      repo.create(
        projectId: projectId,
        recipientEmail: 'person@example.com',
        role: ProjectMemberRole.viewer,
      ),
      throwsFormatException,
    );
  });

  test('Revoke rejects another invitation identity', () async {
    final repo = ProjectInvitationsRepository(
      client((_) async => response(invitation(id: otherId, status: 'Revoked'))),
    );

    await expectLater(
      repo.revoke(projectId: projectId, invitationId: exportId),
      throwsFormatException,
    );
  });

  test('Revoke rejects a response that remains pending', () async {
    final repo = ProjectInvitationsRepository(
      client((_) async => response(invitation())),
    );

    await expectLater(
      repo.revoke(projectId: projectId, invitationId: exportId),
      throwsFormatException,
    );
  });
}
