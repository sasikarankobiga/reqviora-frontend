import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../domain/download_port.dart';

class BrowserDownload implements DownloadPort {
  @override
  void saveZip(String filename, List<int> bytes) {
    final blob = web.Blob(
      <web.BlobPart>[Uint8List.fromList(bytes).toJS].toJS,
      web.BlobPropertyBag(type: 'application/zip'),
    );
    final url = web.URL.createObjectURL(blob);
    final link =
        web.HTMLAnchorElement()
          ..href = url
          ..download = filename;
    web.document.body?.append(link);
    try {
      link.click();
    } finally {
      link.remove();
      web.URL.revokeObjectURL(url);
    }
  }
}

DownloadPort createDownloader() => BrowserDownload();
