import '../core/api_client.dart';
import '../core/ui.dart';
import '../models/gestion.dart';

class AdminService {
  static Future<StatsAdmin> stats() async =>
      StatsAdmin.fromJson(await ApiClient.get('/admin/stats/') as Map<String, dynamic>);

  static Future<List<UtilisateurAdmin>> utilisateurs({String? role}) async {
    final data = await ApiClient.get('/admin/utilisateurs/', query: {'role': ?role});
    return listeJson(data).map(UtilisateurAdmin.fromJson).toList();
  }

  static Future<void> creerUtilisateur({
    required String email,
    required String nom,
    required String motDePasse,
    required String role,
  }) =>
      ApiClient.post('/admin/utilisateurs/', body: {
        'email': email,
        'nom': nom,
        'password': motDePasse,
        'role': role,
      });

  static Future<void> activerUtilisateur(int id, bool actif) =>
      ApiClient.patch('/admin/utilisateurs/$id/', body: {'is_active': actif});

  static Future<void> supprimerUtilisateur(int id) => ApiClient.delete('/admin/utilisateurs/$id/');

  static Future<List<CommerceAdmin>> commerces({String? statut}) async {
    final data = await ApiClient.get('/admin/commerces/', query: {'statut': ?statut});
    return listeJson(data).map(CommerceAdmin.fromJson).toList();
  }

  static Future<void> changerStatutCommerce(int id, String statut) =>
      ApiClient.patch('/admin/commerces/$id/', body: {'statut': statut});

  static Future<void> supprimerCommerce(int id) => ApiClient.delete('/admin/commerces/$id/');
}