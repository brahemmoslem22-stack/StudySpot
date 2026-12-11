import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Message to show once the file is saved.
const savedMessage = 'Downloaded: check your Downloads folder';

/// Makes the browser download the file (it lands in the Downloads folder).
Future<void> saveAndOpenFile(Uint8List bytes, String fileName) async {
  final blob = web.Blob([bytes.toJS].toJS);
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body!.appendChild(link);
  link.click();
  link.remove();
  // Give the browser time to start the download before freeing the file
  Future.delayed(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
}
