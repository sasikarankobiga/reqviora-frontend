import 'dart:convert';
import 'package:archive/archive.dart';
import '../../workspace/domain/source_picker.dart';

/// Extract only bounded text, never execute or unpack uploaded files onto disk.
String? extractStudioSource(SourceFile file) {
  final name=file.name.toLowerCase();
  if(name.endsWith('.txt'))return utf8.decode(file.bytes,allowMalformed:true);
  if(!name.endsWith('.docx'))return null;
  final archive=ZipDecoder().decodeBytes(file.bytes);
  if(archive.length>1000)throw const FormatException('Document has too many entries.');
  final entry=archive.where((e)=>e.name=='word/document.xml'&&e.isFile).firstOrNull;
  if(entry==null||entry.size>2000000)throw const FormatException('DOCX text is missing or too large.');
  final xml=utf8.decode(entry.content,allowMalformed:true);
  return xml.replaceAll(RegExp(r'</w:p>'), '\n').replaceAll(RegExp(r'<[^>]+>'),'')
    .replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&').trim();
}
