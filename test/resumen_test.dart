import 'package:flutter_test/flutter_test.dart';
import 'package:platica/data/db.dart';
import 'package:platica/dominio/resumen.dart';

Gasto mov(String tipo, int cop, {int? cat, bool ignorado = false}) => Gasto(
      id: 0,
      tipo: tipo,
      descripcion: tipo,
      montoOriginal: cop,
      moneda: 'COP',
      tasaACop: 1.0,
      montoCop: cop,
      categoriaId: cat,
      fecha: DateTime(2026, 11, 10),
      ignorado: ignorado,
    );

void main() {
  test('suma gastos por categoría, separa ingresos y ahorro, y excluye ignorados', () {
    final r = resumir([
      mov('gasto', 10000, cat: 1),
      mov('gasto', 5000, cat: 1),
      mov('gasto', 20000, cat: 2),
      mov('gasto', 99999, cat: 2, ignorado: true),
      mov('ingreso', 100000),
      mov('ahorro', 15000),
    ]);
    expect(r.gastado, 35000);
    expect(r.numGastos, 3);
    expect(r.porCategoria, {1: 15000, 2: 20000});
    expect(r.ingresos, 100000);
    expect(r.ahorrado, 15000);
    expect(r.quedan, 50000); // 100.000 − 35.000 − 15.000
  });

  test('variacionPct no inventa un % si el periodo anterior estaba vacío', () {
    expect(variacionPct(80, 100), -20);
    expect(variacionPct(150, 100), 50);
    expect(variacionPct(80, 0), isNull);
  });
}
