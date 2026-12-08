import '../data/db.dart';
import 'moneda.dart';
import 'resumen.dart';

/// Resumen en texto de los movimientos del mes actual y del anterior, para el asistente.
/// Solo se envía esto a Gemini: totales, gasto por categoría y los últimos `max` movimientos.
String contextoAsistente({
  required List<Gasto> actual,
  required List<Gasto> previo,
  required List<Categoria> categorias,
  required DateTime ahora,
  int max = 50,
}) {
  String cat(int? id) => categorias.where((c) => c.id == id).firstOrNull?.nombre ?? 'Sin categoría';
  String fecha(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String bloque(String titulo, List<Gasto> mov) {
    final r = resumir(mov);
    final cats = r.porCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return [
      '$titulo: gastado ${formatear(r.gastado, 'COP')}, ingresos ${formatear(r.ingresos, 'COP')}, '
          'ahorro ${formatear(r.ahorrado, 'COP')}.',
      for (final e in cats) '  - ${cat(e.key)}: ${formatear(e.value, 'COP')}',
    ].join('\n');
  }

  final recientes = (actual.where((g) => !g.ignorado).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha)))
      .take(max);
  return [
    'Hoy es ${fecha(ahora)}. Montos en pesos colombianos (COP).',
    bloque('Mes actual', actual),
    bloque('Mes anterior', previo),
    'Últimos movimientos del mes actual:',
    for (final g in recientes)
      '- ${fecha(g.fecha)} ${g.tipo} ${formatear(g.montoCop, 'COP')} ${g.descripcion} (${cat(g.categoriaId)})',
  ].join('\n');
}
