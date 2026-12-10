import 'dart:convert';

import 'package:web/web.dart' as web;

import '../../workspace/data/browser_file_picker.dart';

Future<String?> pickStudioLogo({web.HTMLInputElement? picker}) async {
  const types = ['image/png', 'image/jpeg', 'image/webp'];
  String? contentType;
  final file = await pickBrowserFile(
    accept: types.join(','),
    maxBytes: 500000,
    sizeError: 'Choose a logo no larger than 500 KB.',
    picker: picker,
    validate: (file) {
      if (!types.contains(file.type)) {
        throw StateError('Choose PNG, JPG or WEBP.');
      }
      contentType = file.type;
    },
  );
  if (file == null) return null;
  return 'data:$contentType;base64,${base64Encode(file.bytes)}';
}
