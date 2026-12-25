import 'package:flutter/material.dart';

import '../services/push_service.dart';
import 'alertes_screen.dart';
import 'commerce_list_screen.dart';
import 'historique_screen.dart';
import 'ticket_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    PushService.ongletDemande.addListener(_ouvrirOnglet);
    PushService.demarrer().catchError((Object e) {
      debugPrint('Notifications indisponibles : $e');
    });
  }

  @override
  void dispose() {
    PushService.ongletDemande.removeListener(_ouvrirOnglet);
    super.dispose();
  }

  void _ouvrirOnglet() {
    final cible = PushService.ongletDemande.value;
    if (cible == null) return;
    PushService.ongletDemande.value = null;
    if (mounted) setState(() => _index = cible);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      CommerceListScreen(onTicketPris: () => setState(() => _index = 1)),
      const TicketScreen(),
      const HistoriqueScreen(),
      const AlertesScreen(),
    ];
    return Scaffold(
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number),
            label: 'Mon ticket',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alertes',
          ),
        ],
      ),
    );
  }
}