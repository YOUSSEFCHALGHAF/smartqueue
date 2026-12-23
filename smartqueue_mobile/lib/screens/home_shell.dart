import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) {
    // Seul l'onglet affiché existe : il se recharge à chaque ouverture et
    // l'onglet « Mon ticket » ferme son WebSocket quand on le quitte.
    final pages = <Widget>[
      CommerceListScreen(onTicketPris: () => setState(() => _index = 1)),
      const TicketScreen(),
      const HistoriqueScreen(),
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
        ],
      ),
    );
  }
}