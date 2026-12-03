// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:convert';
import 'dart:typed_data';
Future<String?> pickStudioLogo() async {
  final input=html.FileUploadInputElement()..accept='image/png,image/jpeg,image/webp';
  input.click();
  await input.onChange.first;
  final file=input.files?.firstOrNull;
  if(file==null)return null;
  if(file.size>500000)throw StateError('Logo exceeds 500 KB limit.');
  if(!['image/png','image/jpeg','image/webp'].contains(file.type))throw StateError('Choose PNG, JPG or WEBP.');
  final reader=html.FileReader()..readAsArrayBuffer(file);
  await reader.onLoad.first;
  final bytes=reader.result;
  if(bytes is! ByteBuffer)throw StateError('Cannot read logo.');
  return 'data:${file.type};base64,${base64Encode(Uint8List.view(bytes))}';
}
