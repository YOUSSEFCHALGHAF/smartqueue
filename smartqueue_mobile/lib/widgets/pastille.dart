import 'package:flutter/material.dart';

import '../core/theme.dart';

class Pastille extends StatelessWidget {
  const Pastille({super.key, required this.texte, required this.fond, required this.couleur});

  final String texte;
  final Color fond;
  final Color couleur;

  factory Pastille.statut(String statut) {
    switch (statut) {
      case 'en_cours':
        return const Pastille(texte: 'En cours', fond: Color(0xFFDDF3EA), couleur: kVert);
      case 'en_attente':
        return const Pastille(texte: 'En attente', fond: Color(0xFFFFF0D1), couleur: Color(0xFF7A4B00));
      case 'traite':
        return const Pastille(texte: 'Traité', fond: Color(0xFFDDF3EA), couleur: kVert);
      default:
        return const Pastille(texte: 'Annulé', fond: Color(0xFFECEDF3), couleur: kTexteDiscret);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(999)),
      child: Text(texte, style: TextStyle(color: couleur, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}