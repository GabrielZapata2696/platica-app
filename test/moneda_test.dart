import 'package:flutter_test/flutter_test.dart';
import 'package:platica/dominio/moneda.dart';

void main() {
  test('formatea COP sin decimales y USD con centavos', () {
    expect(formatear(12500, 'COP'), r'$ 12.500');
    expect(formatear(1500000, 'COP'), r'$ 1.500.000');
    expect(formatear(2050, 'USD'), 'USD 20,50');
    expect(formatear(-15000, 'COP'), r'-$ 15.000');
  });

  test('parsearCentavos acepta coma o punto y rechaza basura', () {
    expect(parsearCentavos('20'), 2000);
    expect(parsearCentavos('20,5'), 2050);
    expect(parsearCentavos('20.50'), 2050);
    expect(parsearCentavos('0,99'), 99);
    expect(parsearCentavos('abc'), isNull);
    expect(parsearCentavos(''), isNull);
    expect(parsearCentavos('1,234'), isNull);
  });

  test('aCop convierte centavos de USD a pesos enteros', () {
    expect(aCop(2000, 3520.45), 70409);
    expect(aCop(0, 3520.45), 0);
  });
}
