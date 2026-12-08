import 'package:flutter_test/flutter_test.dart';
import 'package:platica/data/db.dart';
import 'package:platica/dominio/contexto_asistente.dart';

Gasto g(int id, DateTime f, int monto,
        {String tipo = 'gasto', bool ignorado = false, int? cat = 1, String d = 'x'}) =>
    Gasto(
        id: id,
        tipo: tipo,
        descripcion: d,
        montoOriginal: monto,
        moneda: 'COP',
        tasaACop: 1,
        montoCop: monto,
        categoriaId: cat,
        fecha: f,
        ignorado: ignorado);

void main() {
  const cats = [Categoria(id: 1, nombre: 'Comida', icono: 'x', color: 0, orden: 0, oculta: false)];

  test('incluye totales, categoría y movimientos; omite ignorados y respeta el máximo', () {
    final t = contextoAsistente(
      actual: [
        g(1, DateTime(2026, 12, 8), 8000, d: 'café'),
        g(2, DateTime(2026, 12, 7), 5000, d: 'oculto', ignorado: true),
        g(3, DateTime(2026, 12, 6), 9000, d: 'almuerzo'),
      ],
      previo: [g(4, DateTime(2026, 11, 3), 20000)],
      categorias: cats,
      ahora: DateTime(2026, 12, 8),
      max: 1,
    );
    expect(t, contains('Hoy es 2026-12-08'));
    expect(t, contains('Mes actual: gastado \$ 17.000'));
    expect(t, contains('Mes anterior: gastado \$ 20.000'));
    expect(t, contains('- Comida'));
    expect(t, contains('café')); // el más reciente, único con max: 1
    expect(t, isNot(contains('almuerzo')));
    expect(t, isNot(contains('oculto')));
  });
}
