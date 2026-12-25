import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../models/gestion.dart';
import '../models/ticket.dart';
import '../services/commercant_service.dart';
import '../services/file_socket_service.dart';
import '../widgets/carte.dart';
import '../widgets/entete.dart';
import '../widgets/pastille.dart';

class FileDirectScreen extends StatefulWidget {
  const FileDirectScreen({super.key, required this.commerce});

  final MonCommerce commerce;

  @override
  State<FileDirectScreen> createState() => _FileDirectScreenState();
}

class _FileDirectScreenState extends State<FileDirectScreen> {
  List<FileConfig> _files = [];
  List<TicketGestion> _tickets = [];
  int? _fileId;
  bool _chargement = true;
  bool _envoi = false;
  bool _enDirect = false;
  String? _erreur;

  FileSocketService? _socket;
  int? _fileEcoutee;

  @override
  void initState() {
    super.initState();
    _chargerFiles();
  }

  @override
  void dispose() {
    _socket?.fermer();
    super.dispose();
  }

  Future<void> _chargerFiles() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final files = (await CommercantService.files()).where((f) => f.active).toList();
      if (!mounted) return;
      setState(() {
        _files = files;
        if (!files.any((f) => f.id == _fileId)) {
          _fileId = files.isEmpty ? null : files.first.id;
        }
      });
      await _chargerTickets();
      if (!mounted) return;
      setState(() => _chargement = false);
      _ecouter();
    } catch (e) {
      if (mounted) {
        setState(() {
          _erreur = '$e';
          _chargement = false;
        });
      }
    }
  }

  Future<void> _chargerTickets() async {
    final id = _fileId;
    if (id == null) {
      if (mounted) setState(() => _tickets = []);
      return;
    }
    final tickets = await CommercantService.tickets(id);
    if (mounted && id == _fileId) setState(() => _tickets = tickets);
  }

  /// Ouvre le WebSocket de la file affichée (et ferme l'ancien si on change de file).
  void _ecouter() {
    if (_fileId == _fileEcoutee) return;
    _socket?.fermer();
    _socket = null;
    _fileEcoutee = _fileId;
    _enDirect = false;
    final id = _fileId;
    if (id != null) {
      _socket = FileSocketService(fileId: id, onEtat: _surEtat)..connecter();
    }
  }

  Future<void> _surEtat(FileEtat etat) async {
    if (!mounted) return;
    setState(() => _enDirect = true);
    try {
      await _chargerTickets();
    } catch (_) {
      // Le message suivant réessaiera.
    }
  }

  Future<void> _choisir(int id) async {
    setState(() {
      _fileId = id;
      _tickets = [];
    });
    _ecouter();
    try {
      await _chargerTickets();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  Future<void> _suivant() async {
    final id = _fileId;
    if (id == null) return;
    setState(() => _envoi = true);
    try {
      final avaitEnCours = _tickets.any((t) => t.enCours);
      final appele = await CommercantService.suivant(id);
      if (!appele && !avaitEnCours && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Aucun client en attente.')));
      }
      await _chargerTickets();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  Future<void> _annuler(TicketGestion ticket) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Annuler le ticket ${ticket.code} ?'),
        content: Text('${ticket.clientNom} perdra sa place dans la file.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Oui, annuler')),
        ],
      ),
    );
    if (confirme != true) return;
    try {
      await CommercantService.annulerTicket(ticket.id);
      await _chargerTickets();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Entete(titre: widget.commerce.nom, sousTitre: 'File en direct'),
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
            FilledButton.tonal(onPressed: _chargerFiles, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    if (_files.isEmpty) {
      return const Center(
        child: Text(
          "Aucune file active.\nCréez-en une dans l'onglet Configuration.",
          textAlign: TextAlign.center,
          style: TextStyle(color: kTexteDiscret),
        ),
      );
    }

    final file = _files.firstWhere((f) => f.id == _fileId);
    final enCours = _tickets.where((t) => t.enCours).firstOrNull;
    final attente = _tickets.where((t) => !t.enCours).toList();
    final String libelle;
    if (attente.isNotEmpty) {
      libelle = enCours == null ? 'Appeler le premier client' : 'Terminer et appeler le suivant';
    } else if (enCours != null) {
      libelle = 'Terminer le ticket en cours';
    } else {
      libelle = 'Aucun client en attente';
    }
    final actif = (attente.isNotEmpty || enCours != null) && !_envoi;

    return RefreshIndicator(
      onRefresh: _chargerTickets,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          if (_files.length > 1) ...[
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final f in _files)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f.nom),
                        selected: f.id == _fileId,
                        onSelected: (_) => _choisir(f.id),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          _carteResume(file, enCours, attente.length),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: actif ? _suivant : null,
            child: _envoi
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text(libelle),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: _enDirect ? kVert : kAmbre),
              const SizedBox(width: 8),
              Text(
                _enDirect ? 'Mise à jour en direct' : 'Connexion au suivi en direct…',
                style: const TextStyle(color: kTexteDiscret, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Tickets actifs',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (_tickets.isEmpty) const Text('Personne dans la file pour le moment.'),
          for (final t in _tickets) ...[
            Carte(
              child: Row(
                children: [
                  Text(t.code,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 14),
                  Expanded(child: Text(t.clientNom)),
                  Pastille.statut(t.statut),
                  IconButton(
                    tooltip: 'Annuler ce ticket',
                    icon: const Icon(Icons.close, color: kRouge),
                    onPressed: () => _annuler(t),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _carteResume(FileConfig file, TicketGestion? enCours, int enAttente) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Text(file.nom, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          const Text('En cours', style: TextStyle(color: Colors.white70, fontSize: 13)),
          Text(
            enCours?.code ?? '—',
            style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.w700),
          ),
          if (enCours != null)
            Text(enCours.clientNom, style: const TextStyle(color: kAmbre, fontSize: 16)),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat('$enAttente', 'En attente'),
              const SizedBox(width: 12),
              _stat('${file.tempsMoyen} min', 'Temps moyen'),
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
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
            Text(libelle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}