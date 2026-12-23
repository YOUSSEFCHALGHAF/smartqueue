import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/commerce.dart';
import '../services/commerce_service.dart';
import '../services/ticket_service.dart';
import '../widgets/carte.dart';

class CommerceDetailScreen extends StatefulWidget {
  const CommerceDetailScreen({super.key, required this.commerceId});

  final int commerceId;

  @override
  State<CommerceDetailScreen> createState() => _CommerceDetailScreenState();
}

class _CommerceDetailScreenState extends State<CommerceDetailScreen> {
  late final Future<Commerce> _futur = CommerceService.detail(widget.commerceId);
  int? _fileChoisie;
  bool _envoi = false;

  Future<void> _prendreTicket(int fileId) async {
    setState(() => _envoi = true);
    try {
      await TicketService.prendre(fileId);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder<Commerce>(
        future: _futur,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          final commerce = snapshot.data!;
          final choisie = _fileChoisie ?? (commerce.files.isEmpty ? null : commerce.files.first.id);
          final file = commerce.files.where((f) => f.id == choisie).firstOrNull;
          final ouvert = file != null && file.priseDistanceActive;

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(commerce.nom,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${commerce.categorie} · ${commerce.adresse}',
                    style: const TextStyle(color: kTexteDiscret)),
                if (commerce.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(commerce.description),
                ],
                const SizedBox(height: 24),
                const Text('Choisir une file',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (commerce.files.isEmpty) const Text('Aucune file ouverte pour le moment.'),
                for (final f in commerce.files) ...[
                  Carte(
                    bordure: f.id == choisie ? kPrimary : null,
                    onTap: () => setState(() => _fileChoisie = f.id),
                    child: Row(
                      children: [
                        Icon(
                          f.id == choisie ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: kPrimary,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.nom,
                                  style: const TextStyle(
                                      fontSize: 16, fontWeight: FontWeight.w600)),
                              Text(
                                f.priseDistanceActive
                                    ? '${f.enAttente} en attente · environ ${f.attenteEstimee} min'
                                    : 'Prise de tickets à distance désactivée',
                                style: const TextStyle(color: kTexteDiscret),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const Spacer(),
                FilledButton(
                  onPressed: (!ouvert || _envoi) ? null : () => _prendreTicket(file.id),
                  child: _envoi
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : Text(ouvert ? 'Prendre un ticket' : 'Prise de tickets indisponible'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}