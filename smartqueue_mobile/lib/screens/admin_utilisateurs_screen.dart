import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../models/gestion.dart';
import '../providers/auth_provider.dart';
import '../services/admin_service.dart';
import '../widgets/carte.dart';
import '../widgets/entete.dart';

const _libellesRoles = {
  'client': 'Client',
  'commercant': 'Commerçant',
  'admin': 'Administrateur',
};

class AdminUtilisateursScreen extends StatefulWidget {
  const AdminUtilisateursScreen({super.key});

  @override
  State<AdminUtilisateursScreen> createState() => _AdminUtilisateursScreenState();
}

class _AdminUtilisateursScreenState extends State<AdminUtilisateursScreen> {
  String? _role;
  late Future<List<UtilisateurAdmin>> _futur = AdminService.utilisateurs();

  void _charger() => setState(() { _futur = AdminService.utilisateurs(role: _role); });

  Future<void> _activer(UtilisateurAdmin u, bool actif) async {
    try {
      await AdminService.activerUtilisateur(u.id, actif);
      _charger();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  Future<void> _supprimer(UtilisateurAdmin u) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Supprimer ${u.nom} ?'),
        content: const Text('Le compte et ses tickets seront supprimés définitivement.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirme != true) return;
    try {
      await AdminService.supprimerUtilisateur(u.id);
      _charger();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  Future<void> _ajouter() async {
    final champs = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FormulaireUtilisateur(),
    );
    if (champs == null) return;
    try {
      await AdminService.creerUtilisateur(
        email: champs['email']!,
        nom: champs['nom']!,
        motDePasse: champs['password']!,
        role: champs['role']!,
      );
      _charger();
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final moi = context.watch<AuthProvider>().utilisateur?.id;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Entete(titre: 'Utilisateurs', sousTitre: 'Administration'),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _puce('Tous', null),
                for (final e in _libellesRoles.entries) _puce(e.value, e.key),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<UtilisateurAdmin>>(
              future: _futur,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('${snapshot.error}', textAlign: TextAlign.center));
                }
                final liste = snapshot.data!;
                if (liste.isEmpty) return const Center(child: Text('Aucun utilisateur.'));
                return ListView.separated(
                  itemCount: liste.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _carte(liste[i], moi),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _ajouter,
            icon: const Icon(Icons.person_add_alt),
            label: const Text('Ajouter un utilisateur'),
          ),
        ],
      ),
    );
  }

  Widget _puce(String libelle, String? role) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(libelle),
        selected: _role == role,
        onSelected: (_) {
          _role = role;
          _charger();
        },
      ),
    );
  }

  Widget _carte(UtilisateurAdmin u, int? moi) {
    final estMoi = u.id == moi;
    return Carte(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.nom, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(u.email, style: const TextStyle(color: kTexteDiscret)),
                Text(_libellesRoles[u.role] ?? u.role,
                    style: const TextStyle(color: kPrimary, fontSize: 13)),
              ],
            ),
          ),
          Switch(value: u.actif, onChanged: estMoi ? null : (v) => _activer(u, v)),
          IconButton(
            tooltip: 'Supprimer',
            icon: Icon(Icons.delete_outline, color: estMoi ? kTexteDiscret : kRouge),
            onPressed: estMoi ? null : () => _supprimer(u),
          ),
        ],
      ),
    );
  }
}

class _FormulaireUtilisateur extends StatefulWidget {
  const _FormulaireUtilisateur();

  @override
  State<_FormulaireUtilisateur> createState() => _FormulaireUtilisateurState();
}

class _FormulaireUtilisateurState extends State<_FormulaireUtilisateur> {
  final _cle = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  String _role = 'client';

  @override
  void dispose() {
    _nom.dispose();
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    Navigator.of(context).pop(<String, String>{
      'nom': _nom.text.trim(),
      'email': _email.text.trim(),
      'password': _motDePasse.text,
      'role': _role,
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
            const Text('Nouvel utilisateur',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nom,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => (v == null || !v.contains('@')) ? 'Adresse e-mail invalide' : null,
              decoration: const InputDecoration(labelText: 'E-mail'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _motDePasse,
              obscureText: true,
              validator: (v) => (v == null || v.length < 8) ? '8 caractères minimum' : null,
              decoration: const InputDecoration(labelText: 'Mot de passe'),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final e in _libellesRoles.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _role == e.key,
                    onSelected: (_) => setState(() => _role = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _valider, child: const Text('Créer le compte')),
          ],
        ),
      ),
    );
  }
}