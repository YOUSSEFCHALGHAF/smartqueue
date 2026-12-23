import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _storage = FlutterSecureStorage();
  static const _cleAccess = 'access';
  static const _cleRefresh = 'refresh';

  static Future<void> save(String access, String refresh) async {
    await _storage.write(key: _cleAccess, value: access);
    await _storage.write(key: _cleRefresh, value: refresh);
  }

  static Future<String?> get access => _storage.read(key: _cleAccess);
  static Future<String?> get refresh => _storage.read(key: _cleRefresh);

  static Future<void> clear() => _storage.deleteAll();
}