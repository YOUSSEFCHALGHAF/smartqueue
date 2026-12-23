import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import 'home_shell.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.initialise) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = auth.utilisateur;
    if (user == null) return const LoginScreen();
    if (!user.estClient) return const _ClientsSeulement();
    return const HomeShell();
  }
}

class _ClientsSeulement extends StatelessWidget {
  const _ClientsSeulement();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storefront_outlined, size: 56, color: kPrimary),
              const SizedBox(height: 16),
              const Text(
                "L'espace commerçant et administrateur arrive bientôt dans l'application.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => context.read<AuthProvider>().deconnecter(),
                child: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}