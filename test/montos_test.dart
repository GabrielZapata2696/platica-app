import 'package:flutter_test/flutter_test.dart';
import 'package:platica/dominio/montos_coloquiales.dart';

void main() {
  test('jerga colombiana a cifras', () {
    expect(normalizarMontos('gasté 15 lucas en el almuerzo'), 'gasté 15000 en el almuerzo');
    expect(normalizarMontos('20 mil de taxi'), '20000 de taxi');
    expect(normalizarMontos('2,5 mil'), '2500');
    expect(normalizarMontos('me costó una luka'), 'me costó 1000');
    expect(normalizarMontos('3 palos de arriendo'), '3000000 de arriendo');
    expect(normalizarMontos('un millón de bono'), '1000000 de bono');
    expect(normalizarMontos('2 millones'), '2000000');
  });

  test('no toca lo que no es jerga', () {
    expect(normalizarMontos('ayer a las 9 gasté 20 en la cena'), 'ayer a las 9 gasté 20 en la cena');
    expect(normalizarMontos('mil pesos'), 'mil pesos');
    expect(normalizarMontos('compré milanesas'), 'compré milanesas');
    expect(normalizarMontos('gasté 12 en lucas jugos'), 'gasté 12 en lucas jugos');
  });
}
