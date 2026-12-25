import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

class Entete extends StatelessWidget {
  const Entete({super.key, required this.titre, this.sousTitre, this.actions = const []});

  final String titre;
  final String? sousTitre;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sousTitre != null)
                Text(sousTitre!, style: const TextStyle(color: Color(0xFF5B6180))),
              Text(titre, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        ...actions,
        IconButton(
          tooltip: 'Se déconnecter',
          icon: const Icon(Icons.logout),
          onPressed: () => context.read<AuthProvider>().deconnecter(),
        ),
      ],
    );
  }
}