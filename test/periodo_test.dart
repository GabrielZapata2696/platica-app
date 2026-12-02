import 'package:flutter_test/flutter_test.dart';
import 'package:platica/dominio/periodo.dart';

void main() {
  test('periodo mensual: límites y vecinos, incluso al cruzar de año', () {
    final p = Periodo.de(DateTime(2026, 12, 15, 10));
    expect(p.inicio, DateTime(2026, 12));
    expect(p.fin, DateTime(2027, 1));
    expect(p.siguiente, Periodo(DateTime(2027, 1)));
    expect(Periodo.de(DateTime(2026, 1, 31)).anterior, Periodo(DateTime(2025, 12)));
  });

  test('contiene: incluye el primer instante y excluye el fin', () {
    final p = Periodo.de(DateTime(2026, 11, 10));
    expect(p.contiene(DateTime(2026, 11, 1)), isTrue);
    expect(p.contiene(DateTime(2026, 11, 30, 23, 59)), isTrue);
    expect(p.contiene(DateTime(2026, 12, 1)), isFalse);
    expect(p.contiene(DateTime(2026, 10, 31, 23, 59)), isFalse);
  });
}
