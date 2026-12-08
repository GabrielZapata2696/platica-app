import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../dominio/periodo.dart';
import '../dominio/resumen.dart';

typedef FilaCategoria = ({Categoria? cat, int gastado});

/// Estado de Inicio: una suscripción por fuente; los gastos se re-suscriben al cambiar de periodo.
class InicioModelo extends ChangeNotifier {
  InicioModelo() {
    _subs.add(repo.watchCategorias().listen((c) {
      _cats = c;
      _cat = true;
      _recalcular();
    }, onError: _fallo));
    _subs.add(repo.watchMetas().listen((m) {
      metas = m;
      _met = true;
      _recalcular();
    }, onError: _fallo));
    _suscribirGastos();
  }

  final _subs = <StreamSubscription<Object?>>[];
  StreamSubscription<List<Gasto>>? _subGastos;

  Periodo periodo = Periodo.de(DateTime.now());

  /// Dirección del último cambio de periodo (-1 atrás, 1 adelante), para la animación.
  int direccion = 0;

  List<Categoria> _cats = const [];
  List<Gasto> _gastos = const [];
  List<Meta> metas = const [];
  bool _cat = false, _gas = false, _met = false;

  bool error = false;
  Resumen resumen = resumir(const []);
  int? pct;
  List<FilaCategoria> filas = const [];
  int aporteMetas = 0;

  bool get cargando => !error && !(_cat && _gas && _met);
  bool get hayPosterior => !periodo.siguiente.inicio.isAfter(DateTime.now());

  void irA(Periodo p) {
    if (p == periodo) return;
    direccion = p.inicio.isBefore(periodo.inicio) ? -1 : 1;
    periodo = p;
    _gas = false;
    _suscribirGastos();
    notifyListeners();
  }

  void reintentar() {
    error = false;
    _gas = false;
    _suscribirGastos();
    notifyListeners();
  }

  void _suscribirGastos() {
    _subGastos?.cancel();
    _subGastos = repo
        .watchGastos(desde: periodo.anterior.inicio, hasta: periodo.fin)
        .listen((g) {
      _gastos = g;
      _gas = true;
      _recalcular();
    }, onError: _fallo);
  }

  void _fallo(Object _) {
    error = true;
    notifyListeners();
  }

  void _recalcular() {
    error = false;
    if (!(_cat && _gas && _met)) return;
    final actual = resumir(_gastos.where((g) => periodo.contiene(g.fecha)));
    final previo = resumir(_gastos.where((g) => periodo.anterior.contiene(g.fecha)));
    resumen = actual;
    pct = variacionPct(actual.gastado, previo.gastado);
    aporteMetas = metas.fold(0, (s, m) => s + m.aporteMensual);
    // Categorías con gasto en el periodo, más las que tienen tope aunque no hayan gastado.
    filas = <FilaCategoria>[
      for (final c in _cats)
        if (actual.porCategoria[c.id] != null || (c.topeMensual != null && !c.oculta))
          (cat: c, gastado: actual.porCategoria[c.id] ?? 0),
      if (actual.porCategoria[null] != null) (cat: null, gastado: actual.porCategoria[null]!),
    ]..sort((a, b) => b.gastado.compareTo(a.gastado));
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subGastos?.cancel();
    super.dispose();
  }
}
