import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'db.g.dart';

class Categorias extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text()();
  TextColumn get icono => text()(); // clave de dominio/iconos.dart
  IntColumn get color => integer()(); // ARGB
  IntColumn get orden => integer()();
  BoolColumn get oculta => boolean().withDefault(const Constant(false))();
  IntColumn get topeMensual => integer().nullable()(); // COP
}

/// Un movimiento: gasto, ingreso o ahorro.
/// Montos en enteros: COP en pesos, USD en centavos. Nunca double.
class Gastos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get tipo => text()(); // gasto | ingreso | ahorro
  TextColumn get descripcion => text()();
  IntColumn get montoOriginal => integer()();
  TextColumn get moneda => text().withDefault(const Constant('COP'))();
  RealColumn get tasaACop => real().withDefault(const Constant(1.0))();
  IntColumn get montoCop => integer()();
  IntColumn get categoriaId => integer().nullable().references(Categorias, #id)();
  DateTimeColumn get fecha => dateTime()();
  BoolColumn get ignorado => boolean().withDefault(const Constant(false))();
}

class Metas extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text()();
  IntColumn get aporteMensual => integer()(); // COP
}

class Ajustes extends Table {
  TextColumn get clave => text()();
  TextColumn get valor => text()();

  @override
  Set<Column> get primaryKey => {clave};
}

// (nombre, clave de ícono, color ARGB)
const _categoriasIniciales = [
  ('Comida', 'restaurant', 0xFFE08A1E),
  ('Supermercado', 'shopping_cart', 0xFF2E9E5B),
  ('Transporte', 'directions_car', 0xFF3B7DD8),
  ('Servicios', 'bolt', 0xFFD9544D),
  ('Salud', 'favorite', 0xFFC2477F),
  ('Ocio', 'movie', 0xFF7B5CD6),
  ('Otros', 'more_horiz', 0xFF7A7A7A),
];

@DriftDatabase(tables: [Categorias, Gastos, Metas, Ajustes])
class Db extends _$Db {
  Db() : super(_abrir());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await batch((b) {
            for (var i = 0; i < _categoriasIniciales.length; i++) {
              final (nombre, icono, color) = _categoriasIniciales[i];
              b.insert(
                categorias,
                CategoriasCompanion.insert(
                    nombre: nombre, icono: icono, color: color, orden: i),
              );
            }
          });
        },
      );

  Future<String?> leerAjuste(String clave) async {
    final f = await (select(ajustes)..where((a) => a.clave.equals(clave))).getSingleOrNull();
    return f?.valor;
  }

  Future<void> guardarAjuste(String clave, String valor) =>
      into(ajustes).insertOnConflictUpdate(AjustesCompanion.insert(clave: clave, valor: valor));
}

LazyDatabase _abrir() => LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase.createInBackground(
          File(p.join(dir.path, 'platica.db')));
    });

/// Instancia única de la base de datos (app personal, sin inyección).
final db = Db();
