import 'package:flutter/material.dart';

import '../tema/espacio.dart';
import '../tema/tema.dart';

/// Encabezado de sección: capitalización normal, color secundario.
class EtiquetaSeccion extends StatelessWidget {
  const EtiquetaSeccion(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Text(texto,
        style: tema.textTheme.labelLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant));
  }
}

/// Tarjeta de métrica (título, valor grande, detalle); tocable si hay `onTap`.
class TarjetaMetrica extends StatelessWidget {
  const TarjetaMetrica({
    super.key,
    required this.titulo,
    required this.valor,
    required this.detalle,
    this.color,
    this.onTap,
  });

  final String titulo, valor, detalle;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Espacio.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: tema.textTheme.bodySmall),
            const SizedBox(height: Espacio.xs),
            Text(valor, style: tema.textTheme.montoMedio.copyWith(color: color)),
            Text(detalle, style: tema.textTheme.bodySmall),
          ]),
        ),
      ),
    );
  }
}
