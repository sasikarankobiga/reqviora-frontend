import 'package:web/web.dart' as web;

import '../domain/source_picker.dart';
import 'browser_file_picker.dart';

Future<SourceFile?> pickAudioFile({web.HTMLInputElement? picker}) =>
    pickBrowserFile(
      accept: '.wav,.mp3,.m4a,.mp4,.webm',
      maxBytes: 25000000,
      sizeError: 'Audio must not exceed 25 MB',
      picker: picker,
    );
