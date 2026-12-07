import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';

const isolatedDocumentText = 'Learners can read a lesson.';

List<SourceFile> isolatedDocuments() => [
  SourceFile(
    'fixture.txt',
    Uint8List.fromList(utf8.encode(isolatedDocumentText)),
  ),
  SourceFile('fixture.docx', _docx()),
  SourceFile('fixture.pdf', _pdf()),
];

Uint8List _docx() {
  final archive = Archive();
  void addXml(String path, String xml) {
    final bytes = utf8.encode(xml);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  }

  addXml('[Content_Types].xml', '''
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
</Types>''');
  addXml('_rels/.rels', '''
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''');
  addXml(
    'word/document.xml',
    '''
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:body><w:p><w:r><w:t>$isolatedDocumentText</w:t></w:r></w:p></w:body></w:document>''',
  );
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Uint8List _pdf() {
  const content = 'BT /F1 12 Tf 72 720 Td ($isolatedDocumentText) Tj ET\n';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
        '/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${content.length} >>\nstream\n${content}endstream',
  ];
  final document = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(document.length); // Every character in the fixture is ASCII.
    document.writeln('${i + 1} 0 obj\n${objects[i]}\nendobj');
  }
  final xref = document.length;
  document.writeln('xref\n0 ${objects.length + 1}\n0000000000 65535 f ');
  for (final offset in offsets) {
    document.writeln('${offset.toString().padLeft(10, '0')} 00000 n ');
  }
  document.writeln('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>');
  document.writeln('startxref\n$xref\n%%EOF');
  return Uint8List.fromList(ascii.encode(document.toString()));
}
