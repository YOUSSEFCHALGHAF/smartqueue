import 'dart:io' show Platform;

class AppConfig {
  /// Mettez l'IP de votre PC (ex. '192.168.1.20') pour tester sur un téléphone réel.
  static String? hoteManuel;

  static String get hote =>
      hoteManuel ?? (Platform.isAndroid ? '192.168.1.124' : '127.0.0.1');

  static String get apiUrl => 'http://$hote:8000/api';

  static String wsFileUrl(int fileId) => 'ws://$hote:8000/ws/files/$fileId/';
}