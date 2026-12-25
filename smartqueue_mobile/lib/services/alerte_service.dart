import '../core/api_client.dart';
import '../models/alerte.dart';

class AlerteService {
  static Future<List<Alerte>> lister() async {
    final data = await ApiClient.get('/notifications/');
    // Liste simple, ou liste paginée {"results": [...]} selon la configuration DRF.
    final liste = data is Map ? data['results'] as List : data as List;
    return liste.map((e) => Alerte.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> toutMarquerLues() async {
    await ApiClient.post('/notifications/lues/');
  }
}