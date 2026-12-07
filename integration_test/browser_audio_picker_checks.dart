import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/workspace/data/browser_audio_picker.dart';
import 'package:web/web.dart' as web;

void registerAudioPickerChecks() {
  testWidgets('Browser audio reader preserves selected bytes and filename', (
    _,
  ) async {
    final input = web.HTMLInputElement();
    final selection = pickAudioFile(picker: input);
    final transfer = web.DataTransfer();
    transfer.items.add(web.File(['RIFF'.toJS].toJS, 'sample.wav'));
    input.files = transfer.files;
    input.dispatchEvent(web.Event('change'));
    final file = await selection;
    expect(file?.name, 'sample.wav');
    expect(file?.bytes, [82, 73, 70, 70]);
  });

  testWidgets('Browser audio picker reports cancellation without a file', (
    _,
  ) async {
    final input = web.HTMLInputElement();
    final selection = pickAudioFile(picker: input);
    input.dispatchEvent(web.Event('cancel'));
    expect(await selection, isNull);
  });
}
