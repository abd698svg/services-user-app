import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// The ONLY place the API host is written (contract §1: never hardcode it elsewhere).
///
/// Override per environment without touching code, e.g. Android emulator:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://smart-services-d5z7.onrender.com/api',
  );
}

/// Thrown by [Api.send] when an authenticated call is made without a stored token.
class SessionExpired implements Exception {
  const SessionExpired();
}

/// Thin wrapper around package:http that adds the contract's standard headers
/// (§1) and centralises session handling (§10: a 401 anywhere except login means
/// "clear the token and go to the login screen").
class Api {
  Api._();

  static const String tokenKey = 'auth_token';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  /// 'ar' or 'en' — sent as Accept-Language.
  static String language = 'ar';

  static Uri uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse('${ApiConfig.baseUrl}$path');
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: {...base.queryParameters, ...query});
  }

  // ---- token storage ------------------------------------------------------

  static Future<String?> readToken() => _storage.read(key: tokenKey);
  static Future<void> saveToken(String token) => _storage.write(key: tokenKey, value: token);
  static Future<void> clearToken() => _storage.delete(key: tokenKey);

  // ---- requests -----------------------------------------------------------

  static Future<http.Response> send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    Map<String, String>? headers,
    bool auth = true,
  }) async {
    final h = <String, String>{
      'Accept': 'application/json',
      'Accept-Language': language,
      if (body != null) 'Content-Type': 'application/json',
    };
    if (auth) {
      final token = await readToken();
      if (token == null) throw const SessionExpired();
      h['Authorization'] = 'Bearer $token';
    }
    if (headers != null) h.addAll(headers);

    final url = uri(path, query);
    final payload = body == null ? null : jsonEncode(body);

    switch (method) {
      case 'GET':
        return http.get(url, headers: h);
      case 'POST':
        return http.post(url, headers: h, body: payload);
      case 'PUT':
        return http.put(url, headers: h, body: payload);
      case 'PATCH':
        return http.patch(url, headers: h, body: payload);
      case 'DELETE':
        return http.delete(url, headers: h, body: payload);
      default:
        throw ArgumentError('Unsupported method $method');
    }
  }

  static Future<http.Response> get(String path,
          {Map<String, String>? query, Map<String, String>? headers, bool auth = true}) =>
      send('GET', path, query: query, headers: headers, auth: auth);

  static Future<http.Response> post(String path,
          {Object? body, Map<String, String>? headers, bool auth = true}) =>
      send('POST', path, body: body, headers: headers, auth: auth);

  static Future<http.Response> put(String path,
          {Object? body, Map<String, String>? headers, bool auth = true}) =>
      send('PUT', path, body: body, headers: headers, auth: auth);

  static Future<http.Response> patch(String path,
          {Object? body, Map<String, String>? headers, bool auth = true}) =>
      send('PATCH', path, body: body, headers: headers, auth: auth);

  // ---- response helpers ---------------------------------------------------

  /// Decodes a JSON object body as UTF-8; returns {} for empty/invalid bodies.
  static Map<String, dynamic> decode(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
      return data is Map<String, dynamic> ? data : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// Stable machine-readable error code (§7); match on this, never on `message`.
  static String? errorCode(http.Response response) => decode(response)['code']?.toString();

  /// Seconds from the Retry-After header of a 429, if present.
  static int? retryAfterSeconds(http.Response response) =>
      int.tryParse(response.headers['retry-after'] ?? '');

  // ---- session handling ---------------------------------------------------

  /// Clears the stored token and replaces the whole navigation stack with /login.
  static Future<void> expireSession(BuildContext context) async {
    await clearToken();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  /// Call right after every authenticated request. Returns true when the response
  /// was a 401 and the user has been sent to login — the caller must then stop.
  ///
  /// Do NOT use this for POST /login, where a 401 means "wrong credentials".
  static Future<bool> handleUnauthorized(BuildContext context, http.Response response) async {
    if (response.statusCode != 401) return false;
    await expireSession(context);
    return true;
  }

  /// Uploads a file as multipart data using the contract's standard headers.
  static Future<http.Response> upload(
    String path, {
    required String field,
    required String filePath,
    String? filename,
    Map<String, String>? headers,
  }) async {
    final token = await readToken();
    if (token == null) throw const SessionExpired();

    final request = http.MultipartRequest('POST', uri(path));
    request.headers.addAll({
      'Accept': 'application/json',
      'Accept-Language': language,
      'Authorization': 'Bearer $token',
      ...?headers,
    });

    request.files.add(await http.MultipartFile.fromPath(
      field,
      filePath,
      filename: filename,
    ));

    final streamed = await request.send();
    return await http.Response.fromStream(streamed);
  }
}
