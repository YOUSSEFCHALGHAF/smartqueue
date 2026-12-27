import '../core/api_client.dart';
import '../models/ticket.dart';
import 'position_service.dart';
class TicketService {
  /*static Future<Ticket> prendre(int fileId) async {
    final data = await ApiClient.post('/files/$fileId/tickets/');
    return Ticket.fromJson(data as Map<String, dynamic>);
  }*/
  static Future<Ticket> prendre(int fileId) async {
    final pos = await PositionService.essayer();
    final data = await ApiClient.post(
      '/files/$fileId/tickets/',
      body: {
        if (pos != null) 'latitude': pos.latitude,
        if (pos != null) 'longitude': pos.longitude,
      },
    );
    return Ticket.fromJson(data as Map<String, dynamic>);
  }

  static Future<List<Ticket>> mesTickets() async {
    final data = await ApiClient.get('/tickets/mes/');
    return (data as List)
        .map((e) => Ticket.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Ticket> detail(int id) async {
    final data = await ApiClient.get('/tickets/$id/');
    return Ticket.fromJson(data as Map<String, dynamic>);
  }

  static Future<Ticket> annuler(int id) async {
    final data = await ApiClient.post('/tickets/$id/annuler/');
    return Ticket.fromJson(data as Map<String, dynamic>);
  }
}