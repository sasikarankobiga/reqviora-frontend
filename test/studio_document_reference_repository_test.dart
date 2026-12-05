import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';

const projectId = '11111111-1111-4111-8111-111111111111';
const documentId = '22222222-2222-4222-8222-222222222222';

Map<String, dynamic> document({
  String project = projectId,
  String id = documentId,
  Object? reference = 'DOC-000001',
}) => {
  'id': id,
  'projectId': project,
  'fileName': 'requirements.pdf',
  'referenceId': reference,
};

void main() {
  StudioInputRepository repository(Object response) {
    final api = ApiClient(
      MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/projects/$projectId/documents');

        return http.Response(
          jsonEncode(response),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    addTearDown(api.dispose);
    return StudioInputRepository(api);
  }

  test('retrieves server DOC reference by document UUID', () async {
    final repo = repository([document()]);

    expect(await repo.listDocumentReferences(projectId), {
      documentId: 'DOC-000001',
    });
  });

  test('missing reference is not fabricated', () async {
    final repo = repository([document(reference: null)]);

    expect(await repo.listDocumentReferences(projectId), isEmpty);
  });

  test('wrong reference prefix is ignored', () async {
    final repo = repository([document(reference: 'PRJ-000001')]);

    expect(await repo.listDocumentReferences(projectId), isEmpty);
  });

  test('cross-project document response is rejected', () async {
    final repo = repository([
      document(project: '33333333-3333-4333-8333-333333333333'),
    ]);

    await expectLater(
      repo.listDocumentReferences(projectId),
      throwsFormatException,
    );
  });

  test('duplicate document identity is rejected', () async {
    final repo = repository([document(), document()]);

    await expectLater(
      repo.listDocumentReferences(projectId),
      throwsFormatException,
    );
  });

  test('invalid document UUID is rejected', () async {
    final repo = repository([document(id: 'invalid-id')]);

    await expectLater(
      repo.listDocumentReferences(projectId),
      throwsFormatException,
    );
  });

  test('malformed document collection is rejected', () async {
    final repo = repository({'items': []});

    await expectLater(
      repo.listDocumentReferences(projectId),
      throwsFormatException,
    );
  });
}
