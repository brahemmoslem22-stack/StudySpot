import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config.dart';

/// An error from the server, with a message we can show to the user.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.fields = const {}});
  final String message;
  final int? status;

  /// Field errors from forms, e.g. {'name': 'Add a group name so others can find it.'}
  final Map<String, String> fields;

  @override
  String toString() => message;
}

/// Talks to the backend. Every screen uses the same `api` object (see the bottom of this file).
class Api {
  final _storage = const FlutterSecureStorage();
  String? _token;

  /// Called when the server says our login expired (set by the Session).
  void Function()? onUnauthorized;

  bool get hasToken => _token != null;
  String? get token => _token;

  Future<void> loadToken() async => _token = await _storage.read(key: 'token');

  Future<void> saveToken(String? token) async {
    _token = token;
    if (token == null) {
      await _storage.delete(key: 'token');
    } else {
      await _storage.write(key: 'token', value: token);
    }
  }

  Map<String, String> get authHeaders =>
      _token == null ? {} : {'Authorization': 'Bearer $_token'};

  Uri uri(String path, [Map<String, dynamic>? query]) {
    final clean = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) clean[k] = v.toString();
    });
    return Uri.parse('$apiBaseUrl/api$path')
        .replace(queryParameters: clean.isEmpty ? null : clean);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) => _send(() => http.get(uri(path, query), headers: authHeaders));

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send(
    () => http.post(
      uri(path),
      headers: {...authHeaders, 'Content-Type': 'application/json'},
      body: jsonEncode(body ?? {}),
    ),
  );

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) =>
      _send(
        () => http.patch(
          uri(path),
          headers: {...authHeaders, 'Content-Type': 'application/json'},
          body: jsonEncode(body),
        ),
      );

  Future<Map<String, dynamic>> delete(String path) =>
      _send(() => http.delete(uri(path), headers: authHeaders));

  /// Sends a form with an optional file (used for documents and chat attachments).
  Future<Map<String, dynamic>> upload(
    String path, {
    required Map<String, String> fields,
    File? file,
    String fileField = 'file',
  }) {
    return _send(() async {
      final req = http.MultipartRequest('POST', uri(path))
        ..headers.addAll(authHeaders)
        ..fields.addAll(fields);
      if (file != null) {
        req.files.add(await http.MultipartFile.fromPath(fileField, file.path));
      }
      return http.Response.fromStream(await req.send());
    });
  }

  /// Downloads a file into the app's folder and returns it.
  Future<File> download(String path, String fileName) async {
    final res = await _raw(() => http.get(uri(path), headers: authHeaders));
    final dir = await getApplicationDocumentsDirectory();
    final safe = fileName.replaceAll(RegExp(r'[^\w.\- ()]'), '_');
    final file = File('${dir.path}/$safe');
    await file.writeAsBytes(res.bodyBytes);
    return file;
  }

  Future<http.Response> _raw(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(const Duration(seconds: 60));
    } on SocketException {
      throw ApiException(
        'No connection to the server. Check your internet and the API address.',
      );
    } on HttpException {
      throw ApiException('No connection to the server.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('The server did not answer. Try again.');
    }
    if (res.statusCode >= 400) {
      String message = 'Something went wrong (${res.statusCode})';
      Map<String, String> fields = {};
      try {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        message = body['error']?.toString() ?? message;
        fields = (body['fields'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, v.toString()),
        );
      } catch (_) {}
      if (res.statusCode == 401) onUnauthorized?.call();
      throw ApiException(message, status: res.statusCode, fields: fields);
    }
    return res;
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() call,
  ) async {
    final res = await _raw(call);
    if (res.body.isEmpty) return {};
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}

final api = Api();
