import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../models/gestion.dart';
import '../services/commercant_service.dart';
import '../widgets/carte.dart';
import '../widgets/entete.dart';

class ConfigFilesScreen extends StatefulWidget {
  const ConfigFilesScreen({super.key});

  @override
  State<ConfigFilesScreen> createState() => _ConfigFilesScreenState();
}

class _ConfigFilesScreenState extends State<ConfigFilesScreen> {
  late Future<List<FileConfig>> _futur = CommercantService.files();

  void _charger() => setState(() { _futur = CommercantService.files(); });

  Future<void> _basculer(FileConfig f, {bool? distance, bool? active}) async {
    try {
      await CommercantService.modifierFile(f.id, {
        'prise_distance_active': ?distance,
        'active': ?active,
      });
      _charger();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  Future<void> _editer([FileConfig? file]) async {
    final champs = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FormulaireFile(file: file),
    );
    if (champs == null) return;
    try {
      if (file == null) {
        await CommercantService.creerFile(champs);
      } else {
        await CommercantService.modifierFile(file.id, champs);
      }
      _charger();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  Future<void> _supprimer(FileConfig f) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Supprimer « ${f.nom} » ?'),
        content: const Text(
          'Tous les tickets de cette file seront supprimés. '
          'Pour simplement arrêter les arrivées, désactivez la file.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirme != true) return;
    try {
      await CommercantService.supprimerFile(f.id);
      _charger();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Entete(titre: 'Mes files', sousTitre: 'Configuration'),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<FileConfig>>(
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
                final files = snapshot.data!;
                if (files.isEmpty) {
                  return const Center(child: Text("Aucune file. Ajoutez la première ci-dessous."));
                }
                return ListView.separated(
                  itemCount: files.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _carte(files[i]),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _editer(),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une file'),
          ),
        ],
      ),
    );
  }

  Widget _carte(FileConfig f) {
    return Carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(f.nom,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: 'Modifier',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editer(f),
              ),
              IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete_outline, color: kRouge),
                onPressed: () => _supprimer(f),
              ),
            ],
          ),
          Text(
            '${f.tempsMoyen} min par ticket · ${f.capaciteMax} places · rayon ${f.rayonMetres} m',
            style: const TextStyle(color: kTexteDiscret),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('File active'),
            value: f.active,
            onChanged: (v) => _basculer(f, active: v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Prise de tickets à distance'),
            value: f.priseDistanceActive,
            onChanged: (v) => _basculer(f, distance: v),
          ),
        ],
      ),
    );
  }
}

class _FormulaireFile extends StatefulWidget {
  const _FormulaireFile({this.file});

  final FileConfig? file;

  @override
  State<_FormulaireFile> createState() => _FormulaireFileState();
}

class _FormulaireFileState extends State<_FormulaireFile> {
  final _cle = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.file?.nom ?? '');
  late final _temps = TextEditingController(text: '${widget.file?.tempsMoyen ?? 10}');
  late final _capacite = TextEditingController(text: '${widget.file?.capaciteMax ?? 50}');
  late final _rayon = TextEditingController(text: '${widget.file?.rayonMetres ?? 500}');

  @override
  void dispose() {
    _nom.dispose();
    _temps.dispose();
    _capacite.dispose();
    _rayon.dispose();
    super.dispose();
  }

  String? _entier(String? v) {
    final n = int.tryParse(v ?? '');
    return (n == null || n <= 0) ? 'Nombre entier positif' : null;
  }

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    Navigator.of(context).pop(<String, dynamic>{
      'nom': _nom.text.trim(),
      'temps_moyen': int.parse(_temps.text),
      'capacite_max': int.parse(_capacite.text),
      'rayon_metres': int.parse(_rayon.text),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _cle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.file == null ? 'Nouvelle file' : 'Modifier la file',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nom,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null,
              decoration: const InputDecoration(labelText: 'Nom de la file'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _temps,
              validator: _entier,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Temps moyen par ticket (min)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _capacite,
              validator: _entier,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Capacité maximale'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _rayon,
              validator: _entier,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Rayon de géolocalisation (m)'),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _valider, child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
  }
}