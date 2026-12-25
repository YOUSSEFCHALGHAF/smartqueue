import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/commerce.dart';
import '../providers/auth_provider.dart';
import '../services/commerce_service.dart';
import '../widgets/carte.dart';
import 'commerce_detail_screen.dart';
import '../services/push_service.dart';
class CommerceListScreen extends StatefulWidget {
  const CommerceListScreen({super.key, required this.onTicketPris});

  /// Appelé quand un ticket vient d'être pris : HomeShell bascule sur l'onglet « Mon ticket ».
  final VoidCallback onTicketPris;

  @override
  State<CommerceListScreen> createState() => _CommerceListScreenState();
}

class _CommerceListScreenState extends State<CommerceListScreen> {
  static const _categories = ['Coiffeur', 'Santé', 'Administration'];

  final _recherche = TextEditingController();
  String? _categorie;
  late Future<List<Commerce>> _futur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  void _charger() {
    _futur = CommerceService.lister(q: _recherche.text, categorie: _categorie);
  }

  Future<void> _rafraichir() async {
    setState(_charger);
    try {
      await _futur;
    } catch (_) {}
  }

  Future<void> _ouvrir(Commerce commerce) async {
    final pris = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CommerceDetailScreen(commerceId: commerce.id)),
    );
    if (pris == true) widget.onTicketPris();
  }

  @override
  Widget build(BuildContext context) {
    final nom = context.watch<AuthProvider>().utilisateur?.nom ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bonjour, $nom', style: const TextStyle(color: kTexteDiscret)),
                    const Text('Où prendre un ticket ?',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Se déconnecter',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await PushService.retirerJeton();
                  if (context.mounted) context.read<AuthProvider>().deconnecter();
                  },
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _recherche,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Rechercher un commerce ou un service',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (_) => setState(_charger),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Tous'),
                    selected: _categorie == null,
                    onSelected: (_) => setState(() {
                      _categorie = null;
                      _charger();
                    }),
                  ),
                ),
                for (final c in _categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: _categorie == c,
                      onSelected: (_) => setState(() {
                        _categorie = c;
                        _charger();
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<Commerce>>(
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
                        FilledButton.tonal(
                          onPressed: () => setState(_charger),
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  );
                }
                final commerces = snapshot.data!;
                return RefreshIndicator(
                  onRefresh: _rafraichir,
                  child: commerces.isEmpty
                      ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                          SizedBox(height: 80),
                          Center(child: Text('Aucun commerce trouvé.')),
                        ])
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: commerces.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, i) => _CarteCommerce(
                            commerce: commerces[i],
                            onTap: () => _ouvrir(commerces[i]),
                          ),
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

class _CarteCommerce extends StatelessWidget {
  const _CarteCommerce({required this.commerce, required this.onTap});

  final Commerce commerce;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final attente = commerce.attenteMin;
    final info = attente == null
        ? 'Aucune file ouverte'
        : '${commerce.totalEnAttente} en attente · environ $attente min';
    return Carte(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(commerce.nom, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('${commerce.categorie} · ${commerce.adresse}',
              style: const TextStyle(color: kTexteDiscret)),
          const SizedBox(height: 8),
          Text(info, style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}