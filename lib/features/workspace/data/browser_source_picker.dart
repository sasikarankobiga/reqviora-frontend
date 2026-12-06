import 'package:web/web.dart' as web;

import '../domain/source_picker.dart';
import 'browser_file_picker.dart';

class BrowserSourcePicker implements SourcePicker {
  const BrowserSourcePicker({this.input});

  final web.HTMLInputElement? input;

  @override
  Future<SourceFile?> pick() => pickBrowserFile(
    accept: '.pdf,.docx,.txt',
    maxBytes: 5000000,
    sizeError: 'Document must not exceed 5 MB',
    picker: input,
  );
}

SourcePicker createSourcePicker() => const BrowserSourcePicker();
