import 'package:flutter_test/flutter_test.dart';
import 'package:platica/dominio/presupuesto.dart';

void main() {
  test('pasarse del tope: exceso, barra llena y sin restante', () {
    const e = EstadoTope(504300, 480000);
    expect(e.excedido, isTrue);
    expect(e.exceso, 24300);
    expect(e.restante, 0);
    expect(e.progreso, 1.0);
  });

  test('dentro del tope: restante y avance proporcional', () {
    const e = EstadoTope(167300, 380000);
    expect(e.excedido, isFalse);
    expect(e.restante, 212700);
    expect(e.exceso, 0);
    expect(e.progreso, closeTo(0.44, 0.01));
  });

  test('justo en el tope no es exceso; sin gasto la barra está vacía', () {
    expect(const EstadoTope(100, 100).excedido, isFalse);
    expect(const EstadoTope(0, 100).progreso, 0.0);
  });
  test('cerca: desde 80% del tope y sin excederlo', () {
    expect(const EstadoTope(79, 100).cerca, isFalse);
    expect(const EstadoTope(80, 100).cerca, isTrue);
    expect(const EstadoTope(100, 100).cerca, isTrue);
    expect(const EstadoTope(101, 100).cerca, isFalse);
  });
}
