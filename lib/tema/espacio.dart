import 'package:flutter/widgets.dart';

/// Escala de espaciado (base 4). No uses números sueltos en padding/SizedBox.
abstract final class Espacio {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Padding estándar de una pantalla.
  static const pagina = EdgeInsets.all(lg);

  /// Alto libre al final de una lista para que la barra de captura no tape la última fila.
  static const finDeLista = 96.0;
}
