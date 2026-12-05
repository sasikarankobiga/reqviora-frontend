import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../workspace/domain/source_picker.dart';

Future<SourceFile?> pickProfileImage({web.HTMLInputElement? picker}) async {
  final input =
      (picker ?? web.HTMLInputElement())
        ..type = 'file'
        ..accept = '.png,.jpg,.jpeg,.webp';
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
      if (file.size <= 0 || file.size > 2 * 1024 * 1024) {
        throw StateError('Choose an image no larger than 2 MB');
      }
      final extension = file.name.split('.').last.toLowerCase();
      if (!['png', 'jpg', 'jpeg', 'webp'].contains(extension)) {
        throw StateError('Choose a PNG, JPEG or WebP image.');
      }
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
