import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../models/ticket.dart';
import '../services/ticket_service.dart';
import '../widgets/carte.dart';
import '../widgets/pastille.dart';

class HistoriqueScreen extends StatefulWidget {
  const HistoriqueScreen({super.key});

  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  late Future<List<Ticket>> _futur;
  final _format = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _futur = TicketService.mesTickets();
  }

  Future<void> _rafraichir() async {
    setState(() { _futur = TicketService.mesTickets(); });
    try {
      await _futur;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Historique des tickets',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<Ticket>>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('${snapshot.error}', textAlign: TextAlign.center));
                }
                final tickets = snapshot.data!;
                if (tickets.isEmpty) {
                  return const Center(child: Text('Aucun ticket pour le moment.'));
                }
                return RefreshIndicator(
                  onRefresh: _rafraichir,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: tickets.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final t = tickets[i];
                      return Carte(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.commerceNom,
                                      style: const TextStyle(
                                          fontSize: 16, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text('${_format.format(t.dateCreation)} · Ticket ${t.code}',
                                      style: const TextStyle(
                                          color: kTexteDiscret, fontSize: 13)),
                                ],
                              ),
                            ),
                            Pastille.statut(t.statut),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}