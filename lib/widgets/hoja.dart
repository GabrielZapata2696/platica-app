import 'package:flutter/material.dart';

import '../tema/espacio.dart';

/// Hoja inferior estándar (drag handle y esquinas vienen del tema).
Future<T?> mostrarHoja<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: builder,
    );

/// Contenido de una hoja: padding estándar + sube con el teclado.
/// `scroll: false` cuando el hijo ya hace scroll (p. ej. dentro de un DraggableScrollableSheet).
class HojaBase extends StatelessWidget {
  const HojaBase({super.key, required this.child, this.scroll = true});

  final Widget child;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final contenido = Padding(
      padding: EdgeInsets.fromLTRB(
          Espacio.lg, 0, Espacio.lg, Espacio.lg + MediaQuery.viewInsetsOf(context).bottom),
      child: child,
    );
    return scroll ? SingleChildScrollView(child: contenido) : contenido;
  }
}
