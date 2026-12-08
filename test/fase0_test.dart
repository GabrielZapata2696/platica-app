import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:platica/dominio/fechas.dart';
import 'package:platica/dominio/moneda.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_CO'));

  test('montoATexto: COP en pesos, USD con coma y dos decimales', () {
    expect(montoATexto(12500, 'COP'), '12500');
    expect(montoATexto(2050, 'USD'), '20,50');
    expect(montoATexto(2005, 'USD'), '20,05');
    expect(montoATexto(99, 'USD'), '0,99');
  });

  test('montoATexto y parsearCentavos son inversos en USD', () {
    expect(parsearCentavos(montoATexto(123456, 'USD')), 123456);
  });

  test('etiquetaFecha: Hoy, Ayer y fecha corta', () {
    final ahora = DateTime(2026, 12, 8, 15);
    expect(etiquetaFecha(DateTime(2026, 12, 8, 9, 5), ahora: ahora), 'Hoy · 09:05');
    expect(etiquetaFecha(DateTime(2026, 12, 7, 23, 0), ahora: ahora), 'Ayer · 23:00');
    expect(etiquetaFecha(DateTime(2026, 12, 3, 18, 0), ahora: ahora), startsWith('3 dic'));
  });
}
