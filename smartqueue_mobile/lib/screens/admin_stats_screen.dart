import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../models/gestion.dart';
import '../services/admin_service.dart';
import '../widgets/carte.dart';
import '../widgets/entete.dart';

class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({super.key});

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  late Future<StatsAdmin> _futur = AdminService.stats();

  void _charger() => setState(() { _futur = AdminService.stats(); });

  Future<void> _rafraichir() async {
    _charger();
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
          const Entete(titre: 'Tableau de bord', sousTitre: 'Administration'),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<StatsAdmin>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${snapshot.error}', textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.tonal(onPressed: _charger, child: const Text('Réessayer')),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(onRefresh: _rafraichir, child: _contenu(snapshot.data!));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _contenu(StatsAdmin s) {
    final tuiles = <Widget>[
      _Tuile('${s.commercesActifs}', 'Commerces actifs'),
      _Tuile('${s.commercesAValider}', 'À valider', alerte: s.commercesAValider > 0),
      _Tuile('${s.clients}', 'Clients'),
      _Tuile('${s.ticketsAujourdhui}', "Tickets aujourd'hui"),
      _Tuile('${s.ticketsTraites}', 'Tickets traités'),
      _Tuile('${s.attenteMoyenneMin} min', 'Attente moyenne'),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.6,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: tuiles,
        ),
        const SizedBox(height: 24),
        const Text('Tickets des 7 derniers jours',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        _graphique(s),
      ],
    );
  }

  Widget _graphique(StatsAdmin s) {
    final totaux = {for (final e in s.ticketsParJour) e.jour: e.total};
    final cle = DateFormat('yyyy-MM-dd');
    final aujourdhui = DateTime.now();
    final jours = [
      for (var i = 6; i >= 0; i--) aujourdhui.subtract(Duration(days: i)),
    ];
    final valeurs = [for (final j in jours) totaux[cle.format(j)] ?? 0];
    final maxi = valeurs.fold<int>(0, (a, b) => b > a ? b : a);

    return Carte(
      child: SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < jours.length; i++)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${valeurs[i]}', style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 4),
                    Container(
                      height: maxi == 0 ? 2 : 2 + (valeurs[i] / maxi) * 96,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: kPrimary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(DateFormat('dd/MM').format(jours[i]),
                        style: const TextStyle(color: kTexteDiscret, fontSize: 11)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile(this.valeur, this.libelle, {this.alerte = false});

  final String valeur;
  final String libelle;
  final bool alerte;

  @override
  Widget build(BuildContext context) {
    return Carte(
      bordure: alerte ? kAmbre : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(valeur, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(libelle, style: const TextStyle(color: kTexteDiscret)),
        ],
      ),
    );
  }
}