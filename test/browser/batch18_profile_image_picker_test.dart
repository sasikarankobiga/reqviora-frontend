@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/auth/data/profile_image_picker_web.dart';
import 'package:web/web.dart' as web;

void selectFile(web.HTMLInputElement input, String name, Uint8List bytes) {
  final transfer = web.DataTransfer();
  transfer.items.add(web.File([bytes.toJS].toJS, name));
  input.files = transfer.files;
  input.dispatchEvent(web.Event('change'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final extension in ['png', 'jpg', 'jpeg', 'webp']) {
    testWidgets('Profile picker preserves $extension filename and bytes', (
      _,
    ) async {
      final input = web.HTMLInputElement();
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final selection = pickProfileImage(picker: input);

      selectFile(input, 'avatar.$extension', bytes);

      final selected = await selection;
      expect(selected, isNotNull);
      expect(selected?.name, 'avatar.$extension');
      expect(selected?.bytes, bytes);
    });
  }

  testWidgets('Profile picker accepts the exact 2 MB limit', (_) async {
    final input = web.HTMLInputElement();
    final selection = pickProfileImage(picker: input);

    selectFile(input, 'avatar.png', Uint8List(2 * 1024 * 1024));

    final selected = await selection;
    expect(selected?.bytes.length, 2 * 1024 * 1024);
  });

  testWidgets('Profile picker rejects oversized files', (_) async {
    final input = web.HTMLInputElement();
    final selection = pickProfileImage(picker: input);
    final assertion = expectLater(selection, throwsStateError);

    selectFile(input, 'avatar.png', Uint8List(2 * 1024 * 1024 + 1));

    await assertion;
  });

  testWidgets('Profile picker rejects unsupported extensions', (_) async {
    final input = web.HTMLInputElement();
    final selection = pickProfileImage(picker: input);
    final assertion = expectLater(selection, throwsStateError);

    selectFile(input, 'avatar.svg', Uint8List.fromList([1, 2, 3]));

    await assertion;
  });

  testWidgets('Profile picker rejects empty files', (_) async {
    final input = web.HTMLInputElement();
    final selection = pickProfileImage(picker: input);
    final assertion = expectLater(selection, throwsStateError);

    selectFile(input, 'avatar.png', Uint8List(0));

    await assertion;
  });

  testWidgets('Profile picker handles cancellation', (_) async {
    final input = web.HTMLInputElement();
    final selection = pickProfileImage(picker: input);

    input.dispatchEvent(web.Event('cancel'));

    expect(await selection, isNull);
  });

  testWidgets('Profile picker handles an empty selection', (_) async {
    final input = web.HTMLInputElement();
    final selection = pickProfileImage(picker: input);

    final transfer = web.DataTransfer();
    input.files = transfer.files;
    input.dispatchEvent(web.Event('change'));

    expect(await selection, isNull);
  });
}
