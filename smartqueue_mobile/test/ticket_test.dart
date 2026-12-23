import 'package:flutter_test/flutter_test.dart';
import 'package:smartqueue_mobile/models/ticket.dart';

void main() {
  test('Ticket.fromJson lit le code et le statut', () {
    final t = Ticket.fromJson({
      'id': 1,
      'file': 3,
      'file_nom': 'Coupe homme',
      'commerce_nom': 'Salon Atlas',
      'code': 'C-001',
      'numero': 1,
      'statut': 'en_attente',
      'personnes_devant': 0,
      'attente_estimee': 10,
      'date_creation': '2026-12-23T09:00:00Z',
    });
    expect(t.code, 'C-001');
    expect(t.actif, true);
    expect(t.personnesDevant, 0);
  });
}