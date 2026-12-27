import 'package:flutter_test/flutter_test.dart';
import 'package:smartqueue_mobile/core/api_client.dart';

void main() {
  test('ApiException garde le code HTTP et le message', () {
    final e = ApiException(401, 'Jeton Firebase invalide.');
    expect(e.statusCode, 401);
    expect(e.message, 'Jeton Firebase invalide.');
  });
}