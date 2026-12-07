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

  testWidgets('Reused audio input clears a previous file before retry', (
    _,
  ) async {
    final input = web.HTMLInputElement()..type = 'file';
    final transfer = web.DataTransfer();
    transfer.items.add(web.File(['RIFF'.toJS].toJS, 'sample.wav'));
    input.files = transfer.files;
    expect(input.files?.length, 1);

    final selection = pickAudioFile(picker: input);
    expect(input.files?.length, 0);
    final reselected = web.DataTransfer();
    reselected.items.add(web.File(['RIFF'.toJS].toJS, 'sample.wav'));
    input.files = reselected.files;
    expect(input.files?.length, 1);
    input.dispatchEvent(web.Event('change'));
    final selected = await selection;
    expect(selected?.name, 'sample.wav');
    expect(selected?.bytes, [82, 73, 70, 70]);

    final retry = pickAudioFile(picker: input);
    expect(input.files?.length, 0);
    input.dispatchEvent(web.Event('cancel'));
    expect(await retry, isNull);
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
