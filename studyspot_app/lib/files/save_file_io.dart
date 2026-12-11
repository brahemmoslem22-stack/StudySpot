import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// Message to show once the file is saved.
const savedMessage = 'Saved on your phone';

/// Writes the file in the app's folder, then opens it with the phone's viewer.
Future<void> saveAndOpenFile(Uint8List bytes, String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes);
  await OpenFilex.open(file.path);
}
