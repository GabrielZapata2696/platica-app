import 'package:flutter/services.dart';

/// Respuesta táctil: `seleccion` al cambiar una opción, `confirmar` al guardar,
/// `alerta` al borrar o pasarse de un tope.
abstract final class Haptica {
  static void seleccion() => HapticFeedback.selectionClick();
  static void confirmar() => HapticFeedback.lightImpact();
  static void alerta() => HapticFeedback.mediumImpact();
}
