import 'package:flutter/foundation.dart' show kIsWeb;

/// Address of the backend API.
///
/// Change it when you run the app:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000
///
///  - Android emulator: http://10.0.2.2:4000  (10.0.2.2 = your computer)
///  - iOS simulator:    http://localhost:4000
///  - Real phone:       http://YOUR-COMPUTER-WIFI-IP:4000
///  - Web version (GitHub Codespaces): leave it empty, the app uses the
///    address of the page it was opened from.
const String _apiBaseUrlFromBuild = String.fromEnvironment('API_BASE_URL');

String get apiBaseUrl {
  if (_apiBaseUrlFromBuild.isNotEmpty) return _apiBaseUrlFromBuild;
  if (kIsWeb) return Uri.base.origin;
  return 'http://10.0.2.2:4000';
}

/// How often an open chat asks the server for new messages.
const Duration chatRefreshEvery = Duration(seconds: 3);
