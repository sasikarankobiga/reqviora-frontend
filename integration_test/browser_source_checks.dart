import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';
import 'package:reqviora_frontend/features/workspace/data/browser_source_picker.dart';
import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';
import 'package:web/web.dart' as web;

import '../test/fixtures/isolated_documents.dart';

void registerDocumentPickerChecks() {
  testWidgets('Cancelling a document selection lets the same input retry', (
    _,
  ) async {
    final input = web.HTMLInputElement();
    final picker = BrowserSourcePicker(input: input);
    final cancelled = picker.pick();
    input.dispatchEvent(web.Event('cancel'));
    expect(await cancelled.timeout(const Duration(seconds: 3)), isNull);

    final selection = picker.pick();
    final transfer = web.DataTransfer();
    transfer.items.add(web.File(['Study room'.toJS].toJS, 'requirements.txt'));
    input.files = transfer.files;
    input.dispatchEvent(web.Event('change'));
    final selected = await selection.timeout(const Duration(seconds: 3));
    expect(selected?.name, 'requirements.txt');
    expect(selected?.bytes, 'Study room'.codeUnits);
  });
}

Future<void> exerciseDocumentSources(ApiClient api, String projectId) async {
  final repository = StudioInputRepository(api);
  final other =
      await api.post('/api/projects', {
            'name': 'Source isolation fixture',
            'description': 'A different disposable project',
          })
          as Map;
  final otherProject = other['id'] as String;
  for (final file in isolatedDocuments()) {
    final page = file.name.endsWith('.pdf') ? 1 : null;
    final document = await repository.uploadDocumentReceipt(projectId, file);
    final path = '/api/projects/$projectId/documents/${document.id}/parse';
    final complete = await api.post(path, {});
    expect(
      validateStudioDocumentText(complete, document.id),
      contains(isolatedDocumentText),
    );
    final segments = (complete as Map)['segments'] as List;
    final evidence = (segments.single as Map)['evidence'] as Map;
    expect(evidence['quote'], contains(isolatedDocumentText));
    expect(evidence['sourceId'], document.id);
    expect(evidence['pageNumber'], page);
    expect(
      await api.getBytes(
        '/api/projects/$projectId/documents/${document.id}/download',
      ),
      file.bytes,
    );
    await expectLater(
      repository.parseDocument(otherProject, document.id),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
    );
  }
  expect(await repository.listDocumentReferences(otherProject), isEmpty);
  await expectLater(
    repository.uploadDocument(
      projectId,
      SourceFile('unsupported.exe', Uint8List(1)),
    ),
    throwsArgumentError,
  );
}
