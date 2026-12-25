import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/alerte.dart';
import '../services/alerte_service.dart';
import '../services/push_service.dart';
import '../widgets/carte.dart';

class AlertesScreen extends StatefulWidget {
  const AlertesScreen({super.key});

  @override
  State<AlertesScreen> createState() => _AlertesScreenState();
}

class _AlertesScreenState extends State<AlertesScreen> {
  late Future<List<Alerte>> _futur;
  final _format = DateFormat('dd/MM/yyyy HH:mm');
  StreamSubscription<dynamic>? _abonnement;

  @override
  void initState() {
    super.initState();
    _charger();
    _abonnement = PushService.messages.listen((_) {
      if (mounted) setState(_charger);
    });
  }

  @override
  void dispose() {
    _abonnement?.cancel();
    super.dispose();
  }

  void _charger() {
    _futur = _chargerEtMarquer();
  }

  Future<List<Alerte>> _chargerEtMarquer() async {
    final alertes = await AlerteService.lister();
    if (alertes.any((a) => !a.lue)) {
      try {
        await AlerteService.toutMarquerLues();
      } on ApiException catch (_) {
        // Pas bloquant : elles seront marquées à la prochaine visite.
      }
    }
    return alertes;
  }

  Future<void> _rafraichir() async {
    setState(_charger);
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
          const Text('Alertes',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<Alerte>>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('${snapshot.error}', textAlign: TextAlign.center));
                }
                final alertes = snapshot.data!;
                if (alertes.isEmpty) {
                  return const Center(child: Text('Aucune alerte pour le moment.'));
                }
                return RefreshIndicator(
                  onRefresh: _rafraichir,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: alertes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _carte(alertes[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _carte(Alerte a) {
    return Carte(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 12),
            child: Icon(Icons.circle, size: 10, color: a.lue ? Colors.transparent : kPrimary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.titre,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(a.message),
                const SizedBox(height: 6),
                Text(_format.format(a.date),
                    style: const TextStyle(color: kTexteDiscret, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}