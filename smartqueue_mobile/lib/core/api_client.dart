import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  /// Appelé quand le renouvellement du jeton a échoué : l'utilisateur doit se reconnecter.
  static void Function()? onSessionExpired;

  static Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${AppConfig.apiUrl}$path').replace(queryParameters: query);

  static Future<Map<String, String>> _headers({required bool auth}) async {
    final headers = {
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    };
    if (auth) {
      final jeton = await TokenStorage.access;
      if (jeton != null) headers['Authorization'] = 'Bearer $jeton';
    }
    return headers;
  }

  static Future<dynamic> get(String path, {Map<String, String>? query, bool auth = true}) =>
      _send('GET', path, query: query, auth: auth);

  static Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);
    
  static Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body, auth: true);

  static Future<dynamic> delete(String path) => _send('DELETE', path, auth: true);

  static Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    required bool auth,
    bool retry = true,
  }) async {
    final uri = _uri(path, query);
    final headers = await _headers(auth: auth);
    final corps = body == null ? null : jsonEncode(body);

    http.Response res;
    try {
      final requete = switch (method) {
        'POST' => http.post(uri, headers: headers, body: corps),
        'PATCH' => http.patch(uri, headers: headers, body: corps),
        'DELETE' => http.delete(uri, headers: headers),
        _ => http.get(uri, headers: headers),
      };
      res = await requete.timeout(const Duration(seconds: 15));
    } on SocketException {
      throw ApiException(0, 'Impossible de joindre le serveur. Vérifiez la connexion.');
    } on TimeoutException {
      throw ApiException(0, 'Le serveur met trop de temps à répondre.');
    }

    // Jeton expiré : on essaie de le renouveler une fois, puis on rejoue la requête.
    if (res.statusCode == 401 && auth && retry && await _renouvelerJeton()) {
      return _send(method, path, query: query, body: body, auth: auth, retry: false);
    }

    final texte = utf8.decode(res.bodyBytes);
    final data = texte.isEmpty ? null : jsonDecode(texte);
    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    if (res.statusCode == 401 && auth) onSessionExpired?.call();
    throw ApiException(res.statusCode, _extraireMessage(data));
  }

  static Future<bool> _renouvelerJeton() async {
    final refresh = await TokenStorage.refresh;
    if (refresh == null) return false;
    try {
      final res = await http.post(
        _uri('/auth/refresh/'),
        headers: await _headers(auth: false),
        body: jsonEncode({'refresh': refresh}),
      );
      if (res.statusCode != 200) return false;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      await TokenStorage.save(data['access'] as String, (data['refresh'] as String?) ?? refresh);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Django renvoie {"detail": "..."}, une liste de messages ou un dictionnaire par champ.
  static String _extraireMessage(dynamic data) {
    if (data == null) return 'Une erreur est survenue.';
    if (data is String) return data;
    if (data is List) return data.map(_extraireMessage).join(' ');
    if (data is Map) {
      if (data['detail'] != null) return _extraireMessage(data['detail']);
      return data.entries.map((e) => '${e.key} : ${_extraireMessage(e.value)}').join('\n');
    }
    return data.toString();
  }
}