import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/ticket.dart';
import '../services/file_socket_service.dart';
import '../services/ticket_service.dart';
import '../widgets/carte.dart';

class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  Ticket? _ticket;
  FileEtat? _etat;
  bool _chargement = true;
  String? _erreur;

  FileSocketService? _socket;
  int? _fileEcoutee;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _socket?.fermer();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final tickets = await TicketService.mesTickets();
      final actifs = tickets.where((t) => t.actif).toList();
      if (!mounted) return;
      setState(() {
        _ticket = actifs.isEmpty ? null : actifs.first;
        _chargement = false;
      });
      _ecouter();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.message;
          _chargement = false;
        });
      }
    }
  }

  /// Ouvre le WebSocket de la file du ticket (et ferme l'ancien si la file change).
  void _ecouter() {
    final fileId = _ticket?.fileId;
    if (fileId == _fileEcoutee) return;
    _socket?.fermer();
    _socket = null;
    _fileEcoutee = fileId;
    _etat = null;
    if (fileId != null) {
      _socket = FileSocketService(fileId: fileId, onEtat: _surEtat)..connecter();
    }
  }

  /// Un message WebSocket = « la file a changé » : on relit son propre ticket.
  Future<void> _surEtat(FileEtat etat) async {
    if (!mounted) return;
    setState(() => _etat = etat);
    final courant = _ticket;
    if (courant == null) return;
    try {
      final maj = await TicketService.detail(courant.id);
      if (mounted) setState(() => _ticket = maj);
    } on ApiException catch (_) {
      // On garde l'affichage actuel ; le prochain message réessaiera.
    }
  }

  Future<void> _annuler() async {
    final ticket = _ticket;
    if (ticket == null) return;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Annuler le ticket ?'),
        content: const Text('Vous perdrez votre place dans la file.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Oui, annuler')),
        ],
      ),
    );
    if (confirme != true) return;
    try {
      await TicketService.annuler(ticket.id);
      await _charger();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mon ticket',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Expanded(child: _contenu()),
        ],
      ),
    );
  }

  Widget _contenu() {
    if (_chargement) return const Center(child: CircularProgressIndicator());
    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: _charger, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    final ticket = _ticket;
    if (ticket == null) {
      return const Center(
        child: Text(
          "Vous n'avez pas de ticket actif.\nChoisissez un commerce dans l'onglet Accueil.",
          textAlign: TextAlign.center,
          style: TextStyle(color: kTexteDiscret),
        ),
      );
    }
    return ListView(
      children: [
        _carteTicket(ticket),
        const SizedBox(height: 16),
        if (ticket.actif) ...[
          Carte(
            child: Row(
              children: [
                Icon(Icons.circle, size: 12, color: _etat == null ? kAmbre : kVert),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _etat == null
                        ? 'Connexion au suivi en direct…'
                        : 'Suivi en direct · ticket en cours : ${_etat!.enCours ?? 'aucun'} · ${_etat!.enAttente} en attente',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: kRouge),
            onPressed: _annuler,
            child: const Text('Annuler mon ticket'),
          ),
        ] else
          FilledButton(onPressed: _charger, child: const Text('Retour')),
      ],
    );
  }

  Widget _carteTicket(Ticket t) {
    final String message;
    if (t.enCours) {
      message = "C'est votre tour !";
    } else if (t.statut == 'traite') {
      message = 'Ticket traité. Merci !';
    } else if (t.statut == 'annule') {
      message = 'Ticket annulé.';
    } else {
      message = '';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Text('${t.commerceNom} · ${t.fileNom}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text(t.code,
              style: const TextStyle(
                  color: Colors.white, fontSize: 64, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (message.isNotEmpty)
            Text(message,
                style: const TextStyle(
                    color: kAmbre, fontSize: 20, fontWeight: FontWeight.w700))
          else
            Row(
              children: [
                _stat('${t.personnesDevant ?? 0}', 'Avant vous'),
                const SizedBox(width: 12),
                _stat('${t.attenteEstimee} min', 'Attente estimée'),
              ],
            ),
        ],
      ),
    );
  }

  Widget _stat(String valeur, String libelle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0x29FFFFFF),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(valeur,
                style: const TextStyle(
                    color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
            Text(libelle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}