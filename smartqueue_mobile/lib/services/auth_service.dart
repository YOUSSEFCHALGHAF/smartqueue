import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../models/user.dart';

class AuthService {
  static Future<AppUser> login(String email, String motDePasse) async {
    try {
      final data = await ApiClient.post(
        '/auth/login/',
        body: {'email': email, 'password': motDePasse},
        auth: false,
      );
      await TokenStorage.save(data['access'] as String, data['refresh'] as String);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        throw ApiException(401, 'E-mail ou mot de passe incorrect.');
      }
      rethrow;
    }
    return me();
  }

  static Future<void> register({
    required String nom,
    required String email,
    required String motDePasse,
  }) async {
    await ApiClient.post(
      '/auth/register/',
      body: {'nom': nom, 'email': email, 'password': motDePasse, 'role': 'client'},
      auth: false,
    );
  }

  static Future<AppUser> me() async {
    final data = await ApiClient.get('/auth/me/');
    return AppUser.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> logout() => TokenStorage.clear();
}