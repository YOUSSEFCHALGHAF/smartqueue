import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../models/gestion.dart';
import '../services/admin_service.dart';
import '../widgets/carte.dart';
import '../widgets/entete.dart';
import '../widgets/pastille.dart';

class AdminCommercesScreen extends StatefulWidget {
  const AdminCommercesScreen({super.key});

  @override
  State<AdminCommercesScreen> createState() => _AdminCommercesScreenState();
}

class _AdminCommercesScreenState extends State<AdminCommercesScreen> {
  static const _filtres = {
    'en_attente': 'En attente',
    'valide': 'Validés',
    'suspendu': 'Suspendus',
  };

  String? _statut = 'en_attente';
  late Future<List<CommerceAdmin>> _futur = AdminService.commerces(statut: _statut);

  void _charger() => setState(() { _futur = AdminService.commerces(statut: _statut); });

  Future<void> _changer(CommerceAdmin c, String statut) async {
    try {
      await AdminService.changerStatutCommerce(c.id, statut);
      _charger();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  Future<void> _supprimer(CommerceAdmin c) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Supprimer « ${c.nom} » ?'),
        content: const Text('Le commerce, ses files et leurs tickets seront supprimés définitivement.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirme != true) return;
    try {
      await AdminService.supprimerCommerce(c.id);
      _charger();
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
          const Entete(titre: 'Commerces', sousTitre: 'Administration'),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final e in _filtres.entries) _puce(e.value, e.key),
                _puce('Tous', null),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<CommerceAdmin>>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('${snapshot.error}', textAlign: TextAlign.center));
                }
                final liste = snapshot.data!;
                if (liste.isEmpty) return const Center(child: Text('Aucun commerce.'));
                return RefreshIndicator(
                  onRefresh: () async {
                    _charger();
                    try {
                      await _futur;
                    } catch (_) {}
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: liste.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _carte(liste[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _puce(String libelle, String? statut) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(libelle),
        selected: _statut == statut,
        onSelected: (_) {
          _statut = statut;
          _charger();
        },
      ),
    );
  }

  Pastille _pastille(String statut) {
    switch (statut) {
      case 'valide':
        return const Pastille(texte: 'Validé', fond: Color(0xFFDDF3EA), couleur: kVert);
      case 'suspendu':
        return const Pastille(texte: 'Suspendu', fond: Color(0xFFFBE3E0), couleur: kRouge);
      default:
        return const Pastille(texte: 'En attente', fond: Color(0xFFFFF0D1), couleur: Color(0xFF7A4B00));
    }
  }

  Widget _carte(CommerceAdmin c) {
    // Les boutons de la carte sont dans une Row : on réduit la largeur minimale du thème.
    final compact = Size(0, 44);
    return Carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(c.nom,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              _pastille(c.statut),
            ],
          ),
          const SizedBox(height: 4),
          Text('${c.categorie} · ${c.adresse}', style: const TextStyle(color: kTexteDiscret)),
          Text('SIRET : ${c.siret}', style: const TextStyle(color: kTexteDiscret)),
          Text('Propriétaire : ${c.proprietaireEmail}', style: const TextStyle(color: kTexteDiscret)),
          const SizedBox(height: 12),
          Row(
            children: [
              if (c.statut != 'valide')
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: compact),
                    onPressed: () => _changer(c, 'valide'),
                    child: Text(c.statut == 'suspendu' ? 'Réactiver' : 'Valider'),
                  ),
                ),
              if (c.statut == 'valide')
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: compact),
                    onPressed: () => _changer(c, 'suspendu'),
                    child: const Text('Suspendre'),
                  ),
                ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete_outline, color: kRouge),
                onPressed: () => _supprimer(c),
              ),
            ],
          ),
        ],
      ),
    );
  }
}