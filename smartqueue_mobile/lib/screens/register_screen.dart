import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/boutons_sociaux.dart';
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  final _confirmation = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _nom.dispose();
    _email.dispose();
    _motDePasse.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    final navigateur = Navigator.of(context);
    try {
      await context.read<AuthProvider>().inscrire(
            nom: _nom.text.trim(),
            email: _email.text.trim(),
            motDePasse: _motDePasse.text,
          );
      // Le compte est créé et connecté : on revient à la racine, AuthGate affiche l'accueil.
      navigateur.popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Créer un compte',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Quelques secondes suffisent pour rejoindre vos files.',
                    style: TextStyle(color: kTexteDiscret)),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nom,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nom complet'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Entrez votre nom.' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Adresse e-mail'),
                  validator: (v) =>
                      (v == null || !v.contains('@')) ? 'Entrez une adresse e-mail valide.' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _motDePasse,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe (8 caractères minimum)'),
                  validator: (v) =>
                      (v == null || v.length < 8) ? 'Au moins 8 caractères.' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirmer le mot de passe'),
                  validator: (v) =>
                      v != _motDePasse.text ? 'Les mots de passe sont différents.' : null,
                ),
                if (_erreur != null) ...[
                  const SizedBox(height: 12),
                  Text(_erreur!, style: const TextStyle(color: kRouge)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _chargement ? null : _valider,
                  child: _chargement
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Text('Créer mon compte'),
                ),
                  const SizedBox(height: 24),
                  const BoutonsSociaux(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}