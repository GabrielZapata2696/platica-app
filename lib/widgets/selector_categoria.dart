import 'package:flutter/material.dart';

import '../data/db.dart';
import '../dominio/iconos.dart';
import '../tema/espacio.dart';
import '../util/haptica.dart';

/// Chips de categoría. Con `etiquetaTodas` agrega una opción que devuelve `null` (filtros).
class SelectorCategoria extends StatelessWidget {
  const SelectorCategoria({
    super.key,
    required this.categorias,
    required this.seleccionada,
    required this.onCambio,
    this.etiquetaTodas,
  });

  final List<Categoria> categorias;
  final int? seleccionada;
  final ValueChanged<int?> onCambio;
  final String? etiquetaTodas;

  @override
  Widget build(BuildContext context) {
    final brillo = Theme.brightnessOf(context);
    return Wrap(
      spacing: Espacio.sm,
      runSpacing: Espacio.xs,
      children: [
        if (etiquetaTodas != null)
          ChoiceChip(
            label: Text(etiquetaTodas!),
            selected: seleccionada == null,
            onSelected: (_) {
              Haptica.seleccion();
              onCambio(null);
            },
          ),
        for (final c in categorias)
          ChoiceChip(
            avatar: Icon(iconos[c.icono], size: 18, color: colorCategoria(c.color, brillo)),
            label: Text(c.nombre),
            selected: seleccionada == c.id,
            onSelected: (_) {
              Haptica.seleccion();
              onCambio(c.id);
            },
          ),
      ],
    );
  }
}
