// Saves a downloaded file and opens it. On the phone it goes in the app's folder and opens
// with the phone's viewer; in the browser (web version) the browser downloads it.
export 'save_file_io.dart' if (dart.library.js_interop) 'save_file_web.dart';
