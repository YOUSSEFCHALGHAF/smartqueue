import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/gestion.dart';
import '../services/commercant_service.dart';
import '../widgets/entete.dart';
import 'config_files_screen.dart';
import 'creer_commerce_screen.dart';
import 'file_direct_screen.dart';

class CommercantShell extends StatefulWidget {
  const CommercantShell({super.key});

  @override
  State<CommercantShell> createState() => _CommercantShellState();
}

class _CommercantShellState extends State<CommercantShell> {
  late Future<MonCommerce?> _futur = CommercantService.monCommerce();
  int _index = 0;

  void _recharger() => setState(() { _futur = CommercantService.monCommerce(); });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MonCommerce?>(
      future: _futur,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return _Message(
            icone: Icons.cloud_off,
            texte: '${snapshot.error}',
            onActualiser: _recharger,
          );
        }
        final commerce = snapshot.data;
        if (commerce == null) return CreerCommerceScreen(onCree: _recharger);
        if (!commerce.valide) {
          final suspendu = commerce.statut == 'suspendu';
          return _Message(
            icone: suspendu ? Icons.block : Icons.hourglass_top,
            texte: suspendu
                ? 'Votre commerce « ${commerce.nom} » est suspendu. Contactez un administrateur.'
                : 'Votre commerce « ${commerce.nom} » est en attente de validation par un administrateur.',
            onActualiser: _recharger,
          );
        }

        final pages = <Widget>[
          FileDirectScreen(commerce: commerce),
          const ConfigFilesScreen(),
        ];
        return Scaffold(
          body: SafeArea(child: pages[_index]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups),
                label: 'File en direct',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune),
                label: 'Configuration',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icone, required this.texte, required this.onActualiser});

  final IconData icone;
  final String texte;
  final VoidCallback onActualiser;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Entete(titre: 'Mon commerce'),
              const Spacer(),
              Center(child: Icon(icone, size: 56, color: kPrimary)),
              const SizedBox(height: 16),
              Text(texte, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 24),
              FilledButton(onPressed: onActualiser, child: const Text('Actualiser')),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}