import '../data/db.dart';

/// Totales de un conjunto de movimientos, en COP. Los ignorados no cuentan.
class Resumen {
  Resumen({
    required this.gastado,
    required this.numGastos,
    required this.ingresos,
    required this.ahorrado,
    required this.porCategoria,
  });

  final int gastado;
  final int numGastos;
  final int ingresos;
  final int ahorrado;
  final Map<int?, int> porCategoria; // categoriaId → COP gastado

  /// Ingresos − gastos − ahorro (el ahorro se aparta, no queda disponible).
  int get quedan => ingresos - gastado - ahorrado;
}

Resumen resumir(Iterable<Gasto> movimientos) {
  var gastado = 0, numGastos = 0, ingresos = 0, ahorrado = 0;
  final porCategoria = <int?, int>{};
  for (final g in movimientos.where((g) => !g.ignorado)) {
    switch (g.tipo) {
      case 'gasto':
        gastado += g.montoCop;
        numGastos++;
        porCategoria.update(g.categoriaId, (v) => v + g.montoCop, ifAbsent: () => g.montoCop);
      case 'ingreso':
        ingresos += g.montoCop;
      case 'ahorro':
        ahorrado += g.montoCop;
    }
  }
  return Resumen(
    gastado: gastado,
    numGastos: numGastos,
    ingresos: ingresos,
    ahorrado: ahorrado,
    porCategoria: porCategoria,
  );
}

/// Cambio porcentual entero respecto al periodo anterior; null si no hay base.
int? variacionPct(int actual, int previo) =>
    previo == 0 ? null : ((actual - previo) * 100 / previo).round();
