import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/auth_provider.dart';

class BoutonsSociaux extends StatefulWidget {
  const BoutonsSociaux({super.key});

  @override
  State<BoutonsSociaux> createState() => _BoutonsSociauxState();
}

class _BoutonsSociauxState extends State<BoutonsSociaux> {
  bool _occupe = false;

  Future<void> _lancer(Future<bool> Function(AuthProvider) action) async {
    final auth = context.read<AuthProvider>();
    setState(() => _occupe = true);
    try {
      final connecte = await action(auth);
      if (connecte && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) montrerErreur(context, e);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('ou', style: TextStyle(color: kTexteDiscret)),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _occupe ? null : () => _lancer((a) => a.connecterGoogle()),
          icon: const Icon(Icons.g_mobiledata, size: 30),
          label: const Text('Continuer avec Google'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _occupe ? null : () => _lancer((a) => a.connecterFacebook()),
          icon: const Icon(Icons.facebook, color: Color(0xFF1877F2)),
          label: const Text('Continuer avec Facebook'),
        ),
        if (_occupe) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator()),
        ],
        const SizedBox(height: 8),
        const Text(
          'Un compte créé avec Google ou Facebook est un compte client.',
          textAlign: TextAlign.center,
          style: TextStyle(color: kTexteDiscret, fontSize: 12),
        ),
      ],
    );
  }
}