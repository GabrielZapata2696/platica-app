import '../data/db.dart';

typedef GrupoDia = ({DateTime dia, List<Gasto> items, int totalGastoCop});

/// Agrupa por día (conserva el orden de entrada; con lista desc salen días recientes primero).
/// El total del día suma solo gastos no ignorados.
List<GrupoDia> agruparPorDia(List<Gasto> gastos) {
  final porDia = <DateTime, List<Gasto>>{};
  for (final g in gastos) {
    porDia.putIfAbsent(DateTime(g.fecha.year, g.fecha.month, g.fecha.day), () => []).add(g);
  }
  return [
    for (final e in porDia.entries)
      (
        dia: e.key,
        items: e.value,
        totalGastoCop: e.value
            .where((g) => g.tipo == 'gasto' && !g.ignorado)
            .fold(0, (s, g) => s + g.montoCop),
      ),
  ];
}

/// Gasto (COP) de cada día del periodo, índice 0 = día 1. Ignora ingresos, ahorros e ignorados.
List<int> gastoPorDia(Iterable<Gasto> gastos, DateTime inicio, DateTime fin) {
  final dias = List.filled(fin.difference(inicio).inDays, 0);
  for (final g in gastos) {
    if (g.tipo != 'gasto' || g.ignorado) continue;
    final i = DateTime(g.fecha.year, g.fecha.month, g.fecha.day).difference(inicio).inDays;
    if (i >= 0 && i < dias.length) dias[i] += g.montoCop;
  }
  return dias;
}
