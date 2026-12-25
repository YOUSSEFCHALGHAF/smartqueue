import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/api_client.dart';

/// Exécuté dans un processus séparé quand l'application est fermée ou en arrière-plan.
/// Android affiche déjà la notification lui-même : rien à faire ici.
@pragma('vm:entry-point')
Future<void> surMessageArrierePlan(RemoteMessage message) async {}

class PushService {
  PushService._();

  /// Permet d'afficher un bandeau depuis n'importe où (voir main.dart).
  static final messagerieKey = GlobalKey<ScaffoldMessengerState>();

  /// Numéro d'onglet à ouvrir après un clic sur une notification (lu par HomeShell).
  static final ongletDemande = ValueNotifier<int?>(null);

  static final _flux = StreamController<RemoteMessage>.broadcast();

  /// Chaque message reçu application ouverte, pour rafraîchir les écrans.
  static Stream<RemoteMessage> get messages => _flux.stream;

  static bool _ecouteurs = false;
  static bool _actif = false;
  static String? _token;

  /// À appeler une fois l'utilisateur connecté.
  static Future<void> demarrer() async {
    final fcm = FirebaseMessaging.instance;
    final permission = await fcm.requestPermission();
    if (permission.authorizationStatus == AuthorizationStatus.denied) return;

    _actif = true;
    await _enregistrerJeton(await fcm.getToken());

    if (_ecouteurs) return;
    _ecouteurs = true;
    fcm.onTokenRefresh.listen(_enregistrerJeton);
    FirebaseMessaging.onMessage.listen(_auPremierPlan);
    FirebaseMessaging.onMessageOpenedApp.listen(_ouvrir);

    // Application lancée par un clic sur une notification alors qu'elle était fermée.
    final initial = await fcm.getInitialMessage();
    if (initial != null) _ouvrir(initial);
  }

  /// À appeler avant la déconnexion : ce téléphone ne doit plus recevoir les alertes de ce compte.
  static Future<void> retirerJeton() async {
    _actif = false;
    final token = _token;
    if (token == null) return;
    try {
      await ApiClient.post('/appareils/retirer/', body: {'token': token});
    } on ApiException catch (_) {
      // Pas bloquant : le serveur réattribue le jeton à la prochaine connexion.
    }
    _token = null;
  }

  static Future<void> _enregistrerJeton(String? token) async {
    if (token == null || !_actif) return;
    _token = token;
    try {
      await ApiClient.post('/appareils/', body: {
        'token': token,
        'plateforme': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
      });
    } on ApiException catch (e) {
      debugPrint('Enregistrement du jeton impossible : $e');
    }
  }

  /// Application ouverte : Android n'affiche rien de lui-même, on montre un bandeau.
  static void _auPremierPlan(RemoteMessage message) {
    _flux.add(message);
    final notif = message.notification;
    final messagerie = messagerieKey.currentState;
    if (notif == null || messagerie == null) return;
    messagerie.hideCurrentSnackBar();
    messagerie.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 5),
        content: Text('${notif.title ?? ''}\n${notif.body ?? ''}'.trim()),
        action: SnackBarAction(label: 'Voir', onPressed: () => _ouvrir(message)),
      ),
    );
  }

  /// Clic sur une notification : les alertes de ticket mènent à « Mon ticket », le reste à « Alertes ».
  static void _ouvrir(RemoteMessage message) {
    const typesTicket = {'ticket_pris', 'votre_tour', 'tour_proche', 'rappel'};
    ongletDemande.value = typesTicket.contains(message.data['type']) ? 1 : 3;
  }
}