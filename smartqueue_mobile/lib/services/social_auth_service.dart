import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../core/token_storage.dart';
import '../models/user.dart';
import 'auth_service.dart';

class SocialAuthService {
  static bool _googleInitialise = false;

  /// Renvoie null si l'utilisateur annule.
  static Future<AppUser?> google() async {
    if (!_googleInitialise) {
      await GoogleSignIn.instance.initialize(serverClientId: AppConfig.googleServerClientId);
      _googleInitialise = true;
    }
    try {
      final compte = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(idToken: compte.authentication.idToken);
      return await _echanger(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw ApiException(0, 'Connexion Google impossible (${e.code.name}).');
    } finally {
      await GoogleSignIn.instance.signOut();
    }
  }

  /// Renvoie null si l'utilisateur annule.
  static Future<AppUser?> facebook() async {
    final resultat = await FacebookAuth.instance.login(permissions: ['email', 'public_profile']);
    if (resultat.status == LoginStatus.cancelled) return null;
    final jeton = resultat.accessToken;
    if (resultat.status != LoginStatus.success || jeton == null) {
      throw ApiException(0, resultat.message ?? 'Connexion Facebook impossible.');
    }
    try {
      return await _echanger(FacebookAuthProvider.credential(jeton.tokenString));
    } finally {
      await FacebookAuth.instance.logOut();
    }
  }

  /// Identifiant du fournisseur -> jeton Firebase -> jetons Smart Queue.
  static Future<AppUser> _echanger(AuthCredential credential) async {
    try {
      final resultat = await FirebaseAuth.instance.signInWithCredential(credential);
      final idToken = await resultat.user!.getIdToken();
      final data = await ApiClient.post(
        '/auth/social/',
        body: {'id_token': idToken},
        auth: false,
      );
      await TokenStorage.save(data['access'] as String, data['refresh'] as String);
      return await AuthService.me();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'account-exists-with-different-credential') {
        throw ApiException(409, 'Un compte existe déjà avec cette adresse via un autre mode de connexion.');
      }
      throw ApiException(0, 'Connexion impossible (${e.code}).');
    } finally {
      // Firebase ne sert qu'à prouver l'identité : la session de l'application est celle de Django.
      await FirebaseAuth.instance.signOut();
    }
  }
}