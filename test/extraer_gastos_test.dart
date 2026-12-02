import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:platica/data/db.dart';
import 'package:platica/ia/extraer_gastos.dart';

Categoria cat(int id, String nombre) =>
    Categoria(id: id, nombre: nombre, icono: 'x', color: 0, orden: id, oculta: false);

final cats = [cat(1, 'Comida'), cat(2, 'Transporte'), cat(7, 'Otros')];
final ahora = DateTime(2026, 11, 30, 11, 50);

/// Envuelve movimientos como los devuelve la API de Gemini.
String respuesta(List<Map<String, Object?>> movimientos) => jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': jsonEncode({'movimientos': movimientos})}
            ]
          }
        }
      ]
    });

void main() {
  test('«ayer a las 9 gasté 20 en la cena y hoy 5 en un café» → 2 movimientos por confirmar', () {
    final r = parsearRespuesta(
      respuesta([
        {'tipo': 'gasto', 'descripcion': 'Cena', 'monto': 20, 'moneda': 'COP', 'categoria': 'Comida', 'fecha': '2026-11-29', 'hora': '21:00'},
        {'tipo': 'gasto', 'descripcion': 'Café', 'monto': 5, 'moneda': 'COP', 'categoria': 'Comida', 'fecha': null, 'hora': null},
      ]),
      cats,
      ahora,
    );
    expect(r, hasLength(2));
    expect(r[0].fecha, DateTime(2026, 11, 29, 21));
    expect(r[0].categoriaId, 1);
    expect(r[1].fecha, ahora); // hoy sin hora → ahora
    expect(r.every((m) => m.porConfirmar), isTrue); // $20 y $5 son sospechosos en COP
  });

  test('«15 lucas» ya llega como 15000 y no pide confirmación', () {
    final r = parsearRespuesta(
      respuesta([
        {'tipo': 'gasto', 'descripcion': 'Almuerzo', 'monto': 15000, 'moneda': 'COP', 'categoria': 'Comida'}
      ]),
      cats,
      ahora,
    );
    expect(r.single.monto, 15000);
    expect(r.single.porConfirmar, isFalse);
  });

  test('USD queda en centavos y no pide confirmación', () {
    final r = parsearRespuesta(
      respuesta([
        {'tipo': 'gasto', 'descripcion': 'Netflix', 'monto': 20.5, 'moneda': 'USD', 'categoria': 'Comida'}
      ]),
      cats,
      ahora,
    );
    expect(r.single.monto, 2050);
    expect(r.single.porConfirmar, isFalse);
  });

  test('categoría desconocida → Otros; ingresos y ahorros sin categoría; sin monto → null', () {
    final r = parsearRespuesta(
      respuesta([
        {'tipo': 'gasto', 'descripcion': 'Cosa', 'monto': 50000, 'moneda': 'COP', 'categoria': 'Mascotas'},
        {'tipo': 'ingreso', 'descripcion': 'Pago', 'monto': 250000, 'moneda': 'COP', 'categoria': 'Comida'},
        {'tipo': 'ahorro', 'descripcion': 'Ahorro', 'monto': null, 'moneda': 'COP'},
      ]),
      cats,
      ahora,
    );
    expect(r[0].categoriaId, 7);
    expect(r[1].categoriaId, isNull);
    expect(r[2].categoriaId, isNull);
    expect(r[2].monto, isNull);
  });

  test('una hora futura o inválida se corrige; nunca queda en el futuro', () {
    final r = parsearRespuesta(
      respuesta([
        {'tipo': 'gasto', 'descripcion': 'A', 'monto': 10000, 'moneda': 'COP', 'categoria': 'Comida', 'fecha': '2026-11-30', 'hora': '23:59'},
        {'tipo': 'gasto', 'descripcion': 'B', 'monto': 10000, 'moneda': 'COP', 'categoria': 'Comida', 'fecha': '2026-11-28', 'hora': '99:99'},
      ]),
      cats,
      ahora,
    );
    expect(r[0].fecha, ahora);
    expect(r[1].fecha, DateTime(2026, 11, 28, 12)); // día pasado sin hora válida → mediodía
  });

  test('una respuesta ilegible da un error legible', () {
    expect(() => parsearRespuesta('{"error": "x"}', cats, ahora), throwsA(isA<IaError>()));
    expect(() => parsearRespuesta('no es json', cats, ahora), throwsA(isA<IaError>()));
  });
}
