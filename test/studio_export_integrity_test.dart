import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_export.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/workspace/data/approval_export_repository.dart';

const projectId = '11111111-1111-4111-8111-111111111111';
const revisionId = '22222222-2222-4222-8222-222222222222';
const exportId = '33333333-3333-4333-8333-333333333333';
const otherId = '44444444-4444-4444-8444-444444444444';

Archive package(StudioDraft draft) =>
    ZipDecoder().decodeBytes(buildStudioDraftZip(draft, projectId).bytes);

Map<String, dynamic> document(Archive archive, String name) {
  final file = archive.files.singleWhere((item) => item.name == name);
  return jsonDecode(utf8.decode(file.content as List<int>))
      as Map<String, dynamic>;
}

ApprovalExportRepository repository(Object body) {
  final api = ApiClient(
    MockClient(
      (_) async => http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json'},
      ),
    ),
  );

  addTearDown(api.dispose);

  return ApprovalExportRepository(api);
}

void main() {
  test('Working draft exports the actual schema version', () {
    final draft = StudioDraft();
    final result = document(package(draft), 'project.json');

    expect(result['schemaVersion'], draft.toJson()['schemaVersion']);
    expect(result['status'], 'working-draft-unapproved');
    expect(result['projectId'], projectId);
  });

  test('Editable component properties survive export', () {
    final draft =
        StudioDraft()
          ..navigationPlacement = 'Sidebar'
          ..headingFontSize = 24;

    draft.screens.add(
      StudioScreen(
        id: 'home',
        name: 'Home',
        elements: ['Button'],
        properties: {
          'Button': {'kind': 'Button', 'label': 'Continue', 'width': 120},
        },
      ),
    );

    final result = document(
      package(draft),
      'editable-component-properties.json',
    );

    final screen = (result['screens'] as List).single as Map;

    expect(screen['screenId'], 'home');
    expect(screen['properties']['Button']['label'], 'Continue');
    expect(screen['properties']['Button']['width'], 120);
    expect(result['navigationPlacement'], 'Sidebar');
    expect(result['headingFontSize'], 24);
  });

  test('Malformed logo is reported rather than silently omitted', () {
    final draft = StudioDraft()..logoData = 'invalid%%%base64';

    final archive = package(draft);
    final manifest = document(archive, 'manifest.json');

    expect(manifest['assetWarnings'], isNotEmpty);
    expect(archive.files.any((f) => f.name.startsWith('assets/logo')), isFalse);
    expect(manifest['status'], 'WORKING_DRAFT_UNAPPROVED');
  });

  test('Manifest hashes match every listed artifact', () {
    final archive = package(StudioDraft());
    final manifest = document(archive, 'manifest.json');
    final entries = manifest['artifacts'] as List;

    expect(manifest['artifactCount'], entries.length);

    for (final entry in entries) {
      final file = archive.files.singleWhere(
        (item) => item.name == entry['file'],
      );

      final bytes = file.content as List<int>;

      expect(bytes.length, entry['sizeBytes']);
      expect(sha256.convert(bytes).toString(), entry['sha256']);
    }
  });

  test('Rejects export receipt for a different approved revision', () async {
    final repo = repository({
      'exportId': exportId,
      'approvedRevisionId': otherId,
    });

    await expectLater(
      repo.createExport(projectId, revisionId),
      throwsFormatException,
    );
  });

  test('Rejects metadata for a different export', () async {
    final repo = repository({
      'exportId': otherId,
      'approvedRevisionId': revisionId,
    });

    await expectLater(
      repo.getExport(projectId, exportId),
      throwsFormatException,
    );
  });

  test('Rejects a revision belonging to another project', () async {
    final repo = repository({'revisionId': revisionId, 'projectId': otherId});

    await expectLater(
      repo.getRevision(projectId, revisionId),
      throwsFormatException,
    );
  });

  test('Rejects invalid export identity in history', () async {
    final repo = repository([
      {'exportId': 'invalid'},
    ]);

    await expectLater(repo.getExports(projectId), throwsFormatException);
  });
}
