import 'package:material_ui/material_ui.dart';

import 'api/api.dart';
import 'models/models.dart';

/// Who is logged in. Screens listen to it to rebuild when the user logs in or out.
class Session extends ChangeNotifier {
  AppUser? user;
  bool loading = true;
  Catalog? _catalog;

  bool get loggedIn => user != null;

  /// Called once when the app starts: reuse the saved login if there is one.
  Future<void> restore() async {
    await api.loadToken();
    api.onUnauthorized = () => logout();
    if (api.hasToken) {
      try {
        final res = await api.get('/auth/me');
        user = AppUser.fromJson(res['user']);
      } catch (_) {
        await api.saveToken(null);
      }
    }
    loading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final res = await api.post('/auth/login', {
      'email': email,
      'password': password,
    });
    await _signedIn(res);
  }

  Future<void> register(Map<String, dynamic> data) async {
    final res = await api.post('/auth/register', data);
    await _signedIn(res);
  }

  Future<void> _signedIn(Map<String, dynamic> res) async {
    await api.saveToken(res['token'] as String);
    user = AppUser.fromJson(res['user']);
    notifyListeners();
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    final res = await api.patch('/users/me', data);
    user = AppUser.fromJson(res['user']);
    notifyListeners();
  }

  Future<void> logout() async {
    await api.saveToken(null);
    user = null;
    notifyListeners();
  }

  /// Exams, tracks, subjects and group choices (downloaded once).
  Future<Catalog> catalog() async =>
      _catalog ??= Catalog.fromJson(await api.get('/catalog'));
}

final session = Session();
