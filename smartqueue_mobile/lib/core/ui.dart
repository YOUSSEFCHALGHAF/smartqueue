import 'package:flutter/material.dart';

import 'api_client.dart';

/// Affiche le message de l'API (ApiException) ou un message générique.
void montrerErreur(BuildContext context, Object erreur) {
  final message = erreur is ApiException ? erreur.message : 'Une erreur est survenue.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Liste simple ou paginée {"results": [...]} : renvoie toujours une liste d'objets JSON.
List<Map<String, dynamic>> listeJson(dynamic data) {
  final liste = data is Map ? data['results'] as List : data as List;
  return liste.cast<Map<String, dynamic>>();
}