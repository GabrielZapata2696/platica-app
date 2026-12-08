import 'package:flutter/material.dart';

import '../data/db.dart';
import '../dominio/iconos.dart';

/// Ícono de categoría en círculo tonal. `categoria == null` = «Sin categoría».
class IconoCategoria extends StatelessWidget {
  const IconoCategoria(this.categoria, {super.key, this.tamano = 40});

  final Categoria? categoria;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final color = colorCategoria(categoria?.color ?? 0xFF7A7A7A, Theme.brightnessOf(context));
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.15)),
      child: Icon(iconos[categoria?.icono] ?? Icons.more_horiz, size: tamano * 0.5, color: color),
    );
  }
}
