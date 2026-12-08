import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platica/dominio/tema_modo.dart';

void main() {
  test('modoDeTema: claro, oscuro y por defecto el sistema', () {
    expect(modoDeTema('claro'), ThemeMode.light);
    expect(modoDeTema('oscuro'), ThemeMode.dark);
    expect(modoDeTema('sistema'), ThemeMode.system);
    expect(modoDeTema(null), ThemeMode.system);
    expect(modoDeTema('raro'), ThemeMode.system);
  });
}
