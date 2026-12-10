import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../domain/source_picker.dart';

Future<SourceFile?> pickBrowserFile({
  required String accept,
  required int maxBytes,
  required String sizeError,
  web.HTMLInputElement? picker,
  void Function(web.File)? validate,
}) async {
  final input =
      (picker ?? web.HTMLInputElement())
        ..type = 'file'
        ..accept = accept;
  final selection = Completer<SourceFile?>();

  void finish([SourceFile? result]) {
    if (!selection.isCompleted) selection.complete(result);
  }

  Future<void> readFile() async {
    try {
      final file = input.files?.item(0);
      if (file == null) {
        finish();
        return;
      }
      if (file.size <= 0 || file.size > maxBytes) {
        throw StateError(sizeError);
      }
      validate?.call(file);
      final buffer = await file.arrayBuffer().toDart.timeout(
        const Duration(seconds: 30),
      );
      finish(SourceFile(file.name, buffer.toDart.asUint8List()));
    } catch (error, stack) {
      if (!selection.isCompleted) selection.completeError(error, stack);
    }
  }

  final change = ((web.Event _) => unawaited(readFile())).toJS;
  final cancel = ((web.Event _) => finish()).toJS;
  input.addEventListener('change', change);
  input.addEventListener('cancel', cancel);
  try {
    // A reused input must not retain the previous selection: choosing the
    // same file again otherwise fires cancel rather than change in browsers.
    input.value = '';
    input.click();
    return await selection.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () {
        finish();
        return null;
      },
    );
  } finally {
    input.removeEventListener('change', change);
    input.removeEventListener('cancel', cancel);
  }
}
