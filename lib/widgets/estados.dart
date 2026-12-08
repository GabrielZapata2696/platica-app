import 'package:flutter/material.dart';

import '../tema/espacio.dart';
import '../tema/tema.dart';

/// Estado vacío con acción opcional (botón). Vale para «aún no hay nada» y «el filtro no coincide».
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({super.key, required this.icono, required this.titulo, this.detalle, this.accion});

  final IconData icono;
  final String titulo;
  final String? detalle;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Espacio.xxl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icono, size: 48, color: tema.colorScheme.outline),
          const SizedBox(height: Espacio.md),
          Text(titulo, style: tema.textTheme.titleMedium, textAlign: TextAlign.center),
          if (detalle != null) ...[
            const SizedBox(height: Espacio.xs),
            Text(detalle!,
                style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center),
          ],
          if (accion != null) ...[const SizedBox(height: Espacio.lg), accion!],
        ]),
      ),
    );
  }
}

/// Error de lectura (p. ej. `snap.hasError` en un StreamBuilder).
class EstadoError extends StatelessWidget {
  const EstadoError({super.key, this.mensaje = 'No pude cargar los datos.', this.onReintentar});

  final String mensaje;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) => EstadoVacio(
        icono: Icons.error_outline,
        titulo: mensaje,
        accion: onReintentar == null
            ? null
            : FilledButton.tonal(onPressed: onReintentar, child: const Text('Reintentar')),
      );
}

/// Barra gris que pulsa; arma esqueletos de pantalla con varias.
class Esqueleto extends StatefulWidget {
  const Esqueleto({super.key, this.ancho, this.alto = 16, this.radio = Radios.sm});

  final double? ancho;
  final double alto;
  final double radio;

  @override
  State<Esqueleto> createState() => _EsqueletoState();
}

class _EsqueletoState extends State<Esqueleto> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Container(
        width: widget.ancho,
        height: widget.alto,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(widget.radio),
        ),
      ),
    );
  }
}
