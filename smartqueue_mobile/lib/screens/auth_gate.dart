import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'admin_shell.dart';
import 'commercant_shell.dart';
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
    if (user.estAdmin) return const AdminShell();
    if (user.estCommercant) return const CommercantShell();
    return const HomeShell();
  }
}