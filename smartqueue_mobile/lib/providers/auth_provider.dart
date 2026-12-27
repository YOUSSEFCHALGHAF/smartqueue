import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/social_auth_service.dart';
class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    ApiClient.onSessionExpired = deconnecter;
  }

  AppUser? utilisateur;
  bool initialise = false;

  /// Au lancement : si un jeton est mémorisé, on récupère directement le profil.
  Future<void> demarrer() async {
    if (await TokenStorage.access != null) {
      try {
        utilisateur = await AuthService.me();
      } on ApiException catch (e) {
        if (e.statusCode == 401) await TokenStorage.clear();
      }
    }
    initialise = true;
    notifyListeners();
  }

  Future<void> connecter(String email, String motDePasse) async {
    utilisateur = await AuthService.login(email, motDePasse);
    notifyListeners();
  }

  Future<void> inscrire({
    required String nom,
    required String email,
    required String motDePasse,
  }) async {
    await AuthService.register(nom: nom, email: email, motDePasse: motDePasse);
    await connecter(email, motDePasse);
  }
    /// Renvoie false si l'utilisateur a annulé la connexion.
  Future<bool> connecterGoogle() async {
    final user = await SocialAuthService.google();
    if (user == null) return false;
    utilisateur = user;
    notifyListeners();
    return true;
  }

  Future<bool> connecterFacebook() async {
    final user = await SocialAuthService.facebook();
    if (user == null) return false;
    utilisateur = user;
    notifyListeners();
    return true;
  }

  Future<void> deconnecter() async {
    await AuthService.logout();
    utilisateur = null;
    notifyListeners();
  }
}