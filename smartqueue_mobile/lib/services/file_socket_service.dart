import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/config.dart';
import '../models/ticket.dart';

class FileSocketService {
  FileSocketService({required this.fileId, required this.onEtat});

  final int fileId;
  final void Function(FileEtat etat) onEtat;

  WebSocketChannel? _channel;
  StreamSubscription? _abonnement;
  bool _ferme = false;
  bool _reconnexionPrevue = false;
  int _tentatives = 0;

  void connecter() {
    _ferme = false;
    _ouvrir();
  }

  Future<void> _ouvrir() async {
    try {
      final channel = WebSocketChannel.connect(Uri.parse(AppConfig.wsFileUrl(fileId)));
      await channel.ready;
      if (_ferme) {
        channel.sink.close();
        return;
      }
      _channel = channel;
      _tentatives = 0;
      _abonnement = channel.stream.listen(
        (message) {
          final data = jsonDecode(message as String) as Map<String, dynamic>;
          onEtat(FileEtat.fromJson(data));
        },
        onDone: _reconnecter,
        onError: (_) => _reconnecter(),
      );
    } catch (_) {
      _reconnecter();
    }
  }

  void _reconnecter() {
    if (_ferme || _reconnexionPrevue) return;
    _reconnexionPrevue = true;
    _abonnement?.cancel();
    _channel = null;
    _tentatives++;
    final delai = Duration(seconds: _tentatives > 5 ? 30 : _tentatives * 2);
    Future.delayed(delai, () {
      _reconnexionPrevue = false;
      if (!_ferme) _ouvrir();
    });
  }

  void fermer() {
    _ferme = true;
    _abonnement?.cancel();
    _channel?.sink.close();
  }
}