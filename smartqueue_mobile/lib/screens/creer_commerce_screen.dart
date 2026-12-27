import 'package:flutter/material.dart';

import '../core/ui.dart';
import '../services/commercant_service.dart';
import '../widgets/entete.dart';
import '../widgets/selecteur_position.dart';

class CreerCommerceScreen extends StatefulWidget {
  const CreerCommerceScreen({super.key, required this.onCree});

  final VoidCallback onCree;

  @override
  State<CreerCommerceScreen> createState() => _CreerCommerceScreenState();
}

class _CreerCommerceScreenState extends State<CreerCommerceScreen> {
  static const _categories = ['Coiffeur', 'Santé', 'Administration'];

  final _cle = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _adresse = TextEditingController();
  final _siret = TextEditingController();
  final _description = TextEditingController();
  String _categorie = _categories.first;
  double? _latitude;
  double? _longitude;
  int _rayon = 500;
  bool _envoi = false;

  @override
  void dispose() {
    _nom.dispose();
    _adresse.dispose();
    _siret.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _obligatoire(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  Future<void> _creer() async {
    if (!_cle.currentState!.validate()) return;
    setState(() => _envoi = true);
    try {
      await CommercantService.creerCommerce(
        nom: _nom.text.trim(),
        categorie: _categorie,
        adresse: _adresse.text.trim(),
        siret: _siret.text.trim(),
        description: _description.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
        rayonMetres: _rayon,
      );
      widget.onCree();
    } catch (e) {
      if (!mounted) return;
      montrerErreur(context, e);
      setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _cle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Entete(titre: 'Créer mon commerce', sousTitre: 'Bienvenue'),
                const SizedBox(height: 8),
                const Text('Un administrateur validera votre commerce avant sa publication.'),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nom,
                  validator: _obligatoire,
                  decoration: const InputDecoration(labelText: 'Nom du commerce'),
                ),
                const SizedBox(height: 16),
                const Text('Catégorie', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in _categories)
                      ChoiceChip(
                        label: Text(c),
                        selected: _categorie == c,
                        onSelected: (_) => setState(() => _categorie = c),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _adresse,
                  validator: _obligatoire,
                  decoration: const InputDecoration(labelText: 'Adresse'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _siret,
                  validator: _obligatoire,
                  decoration: const InputDecoration(labelText: 'SIRET / matricule fiscal'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description (facultatif)'),
                ),
                const SizedBox(height: 16),
                SelecteurPosition(
                  latitude: _latitude,
                  longitude: _longitude,
                  rayon: _rayon,
                  onChanged: (lat, lng, r) {
                    _latitude = lat;
                    _longitude = lng;
                    _rayon = r;
                  },
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _envoi ? null : _creer,
                  child: _envoi
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Text('Créer mon commerce'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}