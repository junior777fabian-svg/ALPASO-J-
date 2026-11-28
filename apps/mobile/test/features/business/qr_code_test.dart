import 'package:alpaso/features/business/data/qr_scanner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lee el código de un QR de Al Paso', () {
    expect(bookingCodeFromQr('ALPASO:K7X9QA'), 'K7X9QA');
    expect(bookingCodeFromQr(' alpaso:k7x9qa\n'), 'K7X9QA');
  });

  test('rechaza lo que no es un QR de reserva', () {
    expect(bookingCodeFromQr('K7X9QA'), isNull);
    expect(bookingCodeFromQr('https://alpaso.pe'), isNull);
    expect(bookingCodeFromQr('ALPASO:'), isNull);
    expect(bookingCodeFromQr("ALPASO:K7X9QA'; drop"), isNull);
  });
}
