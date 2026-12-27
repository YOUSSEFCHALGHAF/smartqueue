import '../core/api_client.dart';
import '../core/ui.dart';
import '../models/gestion.dart';

class CommercantService {
  /// Django accepte 6 décimales au maximum (environ 10 cm de précision).
  static double? _arrondir(double? v) =>
      v == null ? null : double.parse(v.toStringAsFixed(6));

  /// Renvoie null tant que le commerçant n'a pas créé son commerce (404).
  static Future<MonCommerce?> monCommerce() async {
    try {
      final data = await ApiClient.get('/commercant/commerce/');
      return MonCommerce.fromJson(data as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  static Future<MonCommerce> creerCommerce({
    required String nom,
    required String categorie,
    required String adresse,
    required String siret,
    String description = '',
    double? latitude,
    double? longitude,
    int rayonMetres = 500,
  }) async {
    final data = await ApiClient.post('/commercant/commerce/', body: {
      'nom': nom,
      'categorie': categorie,
      'adresse': adresse,
      'siret': siret,
      'description': description,
      'latitude': _arrondir(latitude),
      'longitude': _arrondir(longitude),
      'rayon_metres': rayonMetres,
    });
    return MonCommerce.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<FileConfig>> files() async {
    final data = await ApiClient.get('/commercant/files/');
    return listeJson(data).map(FileConfig.fromJson).toList();
  }

  static Future<void> creerFile(Map<String, dynamic> champs) =>
      ApiClient.post('/commercant/files/', body: champs);

  static Future<void> modifierFile(int id, Map<String, dynamic> champs) =>
      ApiClient.patch('/commercant/files/$id/', body: champs);

  static Future<void> supprimerFile(int id) => ApiClient.delete('/commercant/files/$id/');

  static Future<List<TicketGestion>> tickets(int fileId) async {
    final data = await ApiClient.get('/commercant/files/$fileId/tickets/');
    return listeJson(data).map(TicketGestion.fromJson).toList();
  }

  /// Appelle le client suivant. Renvoie false s'il n'y avait plus personne en attente.
  static Future<bool> suivant(int fileId) async {
    final data = await ApiClient.post('/commercant/files/$fileId/suivant/');
    return data is Map<String, dynamic> && data.containsKey('code');
  }

  static Future<void> annulerTicket(int ticketId) =>
      ApiClient.post('/commercant/tickets/$ticketId/annuler/');
}