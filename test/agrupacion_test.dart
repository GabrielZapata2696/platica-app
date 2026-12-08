import 'package:flutter_test/flutter_test.dart';
import 'package:platica/data/db.dart';
import 'package:platica/dominio/agrupacion.dart';

Gasto g(int id, DateTime f, int monto, {String tipo = 'gasto', bool ignorado = false}) => Gasto(
    id: id,
    tipo: tipo,
    descripcion: 'x',
    montoOriginal: monto,
    moneda: 'COP',
    tasaACop: 1,
    montoCop: monto,
    fecha: f,
    ignorado: ignorado);

void main() {
  test('vacío', () => expect(agruparPorDia([]), isEmpty));

  test('agrupa por día, conserva orden y suma solo gastos no ignorados', () {
    final r = agruparPorDia([
      g(1, DateTime(2026, 12, 8, 20), 100),
      g(2, DateTime(2026, 12, 8, 9), 50, ignorado: true),
      g(3, DateTime(2026, 12, 8, 8), 900, tipo: 'ingreso'),
      g(4, DateTime(2026, 12, 7, 23), 30),
      g(5, DateTime(2026, 12, 7, 1), 20),
    ]);
    expect(r.map((x) => x.dia), [DateTime(2026, 12, 8), DateTime(2026, 12, 7)]);
    expect(r[0].items.map((x) => x.id), [1, 2, 3]);
    expect(r[0].totalGastoCop, 100);
    expect(r[1].totalGastoCop, 50);
  });

  test('gastoPorDia suma por día e ignora ingresos, ahorros e ignorados', () {
    final inicio = DateTime(2026, 2);
    final fin = DateTime(2026, 3);
    final r = gastoPorDia([
      g(1, DateTime(2026, 2, 1, 9), 100),
      g(2, DateTime(2026, 2, 1, 20), 50),
      g(3, DateTime(2026, 2, 28, 23), 70),
      g(4, DateTime(2026, 2, 5), 999, tipo: 'ingreso'),
      g(5, DateTime(2026, 2, 6), 999, ignorado: true),
      g(6, DateTime(2026, 3, 1), 999), // fuera del periodo
    ], inicio, fin);
    expect(r.length, 28);
    expect(r[0], 150);
    expect(r[27], 70);
    expect(r.fold(0, (a, b) => a + b), 220);
  });
}
