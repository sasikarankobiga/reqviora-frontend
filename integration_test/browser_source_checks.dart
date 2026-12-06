import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';
import 'package:reqviora_frontend/features/workspace/data/browser_source_picker.dart';
import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';
import 'package:web/web.dart' as web;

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
    expect(selected?.bytes, utf8.encode('Study room'));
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
  final fixtures = [
    (
      SourceFile(
        'requirements.txt',
        Uint8List.fromList(utf8.encode('Tamil source: தமிழ் பதிவு')),
      ),
      'தமிழ் பதிவு',
      null,
    ),
    (
      SourceFile('requirements.docx', _docx()),
      'Document booking requirement',
      null,
    ),
    (SourceFile('requirements.pdf', _pdf()), 'PDF booking requirement', 1),
  ];

  for (final (file, expected, page) in fixtures) {
    final document = await repository.uploadDocumentReceipt(projectId, file);
    final path = '/api/projects/$projectId/documents/${document.id}/parse';
    final complete = await api.post(path, {});
    expect(
      validateStudioDocumentText(complete, document.id),
      contains(expected),
    );
    final segments = (complete as Map)['segments'] as List;
    final evidence = (segments.single as Map)['evidence'] as Map;
    expect(evidence['quote'], contains(expected));
    expect(evidence['sourceId'], document.id);
    expect(evidence['pageNumber'], page);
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

Uint8List _docx() {
  final xml = utf8.encode(
    '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
    '<w:body><w:p><w:r><w:t>Document booking requirement</w:t></w:r></w:p></w:body></w:document>',
  );
  final archive =
      Archive()..addFile(ArchiveFile('word/document.xml', xml.length, xml));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Uint8List _pdf() {
  const text = 'BT /F1 12 Tf 50 750 Td (PDF booking requirement) Tj ET\n';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
        '/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${text.length} >>\nstream\n${text}endstream',
  ];
  final result = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(result.length);
    result.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = result.length;
  result.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    result.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  result.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return Uint8List.fromList(ascii.encode(result.toString()));
}
