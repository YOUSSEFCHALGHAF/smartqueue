import '../core/api_client.dart';
import '../models/commerce.dart';

class CommerceService {
  static Future<List<Commerce>> lister({String? q, String? categorie}) async {
    final query = <String, String>{
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      'categorie': ?categorie,
    };
    final data = await ApiClient.get('/commerces/', query: query.isEmpty ? null : query);
    return (data as List)
        .map((e) => Commerce.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Commerce> detail(int id) async {
    final data = await ApiClient.get('/commerces/$id/');
    return Commerce.fromJson(data as Map<String, dynamic>);
  }
}