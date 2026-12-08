import 'package:drift/drift.dart'
    show ComparableExpr, InsertMode, OrderingTerm, Value;

import 'db.dart';

/// Único punto de acceso a la base para las pantallas (no uses `db.select` en `pantallas/`).
class Repositorio {
  const Repositorio();

  // ---- Categorías ----
  Stream<List<Categoria>> watchCategorias({bool soloVisibles = false}) {
    final q = db.select(db.categorias)..orderBy([(c) => OrderingTerm.asc(c.orden)]);
    if (soloVisibles) q.where((c) => c.oculta.equals(false));
    return q.watch();
  }

  Future<List<Categoria>> categoriasVisibles() => watchCategorias(soloVisibles: true).first;

  Future<void> crearCategoria(CategoriasCompanion c) => db.into(db.categorias).insert(c);

  Future<void> actualizarCategoria(Categoria c) => db.update(db.categorias).replace(c);

  Future<void> reordenarCategorias(List<Categoria> enOrden) => db.batch((b) {
        for (var i = 0; i < enOrden.length; i++) {
          b.update(db.categorias, CategoriasCompanion(orden: Value(i)),
              where: (c) => c.id.equals(enOrden[i].id));
        }
      });

  // ---- Movimientos ----
  /// Más recientes primero. `desde` inclusive, `hasta` exclusive; ambos opcionales.
  Stream<List<Gasto>> watchGastos({DateTime? desde, DateTime? hasta}) {
    final q = db.select(db.gastos)..orderBy([(g) => OrderingTerm.desc(g.fecha)]);
    if (desde != null) q.where((g) => g.fecha.isBiggerOrEqualValue(desde));
    if (hasta != null) q.where((g) => g.fecha.isSmallerThanValue(hasta));
    return q.watch();
  }

  /// Devuelve el id nuevo (sirve para "Deshacer" con `borrarGasto`).
  Future<int> guardarGasto(GastosCompanion g) => db.into(db.gastos).insert(g);

  Future<void> guardarGastos(List<GastosCompanion> gs) =>
      db.batch((b) => b.insertAll(db.gastos, gs));

  Future<void> actualizarGasto(Gasto g) => db.update(db.gastos).replace(g);

  Future<void> borrarGasto(int id) =>
      (db.delete(db.gastos)..where((g) => g.id.equals(id))).go();

  Future<void> ignorarGasto(int id, {required bool ignorado}) =>
      (db.update(db.gastos)..where((g) => g.id.equals(id)))
          .write(GastosCompanion(ignorado: Value(ignorado)));

  /// Para "Deshacer" tras borrar: vuelve a insertar con el mismo id.
  Future<void> restaurarGasto(Gasto g) =>
      db.into(db.gastos).insert(g, mode: InsertMode.insertOrReplace);

  // ---- Metas ----
  Stream<List<Meta>> watchMetas() => db.select(db.metas).watch();

  Future<void> crearMeta(String nombre, int aporteMensual) =>
      db.into(db.metas).insert(MetasCompanion.insert(nombre: nombre, aporteMensual: aporteMensual));

  Future<void> actualizarMeta(Meta m) => db.update(db.metas).replace(m);

  Future<void> borrarMeta(int id) => (db.delete(db.metas)..where((m) => m.id.equals(id))).go();

  Future<void> restaurarMeta(Meta m) =>
      db.into(db.metas).insert(m, mode: InsertMode.insertOrReplace);

  // ---- Ajustes ----
  Future<String?> leerAjuste(String clave) => db.leerAjuste(clave);

  Future<void> guardarAjuste(String clave, String valor) => db.guardarAjuste(clave, valor);

  Stream<String?> watchAjuste(String clave) =>
      (db.select(db.ajustes)..where((a) => a.clave.equals(clave)))
          .watchSingleOrNull()
          .map((a) => a?.valor);
}

const repo = Repositorio();
