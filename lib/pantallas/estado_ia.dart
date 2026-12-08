import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/repositorio.dart';
import '../ia/extraer_gastos.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import 'revision.dart';

/// Llama a la IA y abre la revisión. Devuelve el mensaje de error, o null si salió bien
/// o si `cancelado()` (la IA no es cancelable: solo se ignora el resultado).
/// `cerrar` cierra la hoja de origen justo antes de abrir la revisión.
Future<String?> procesarYRevisar(
  BuildContext padre,
  String texto, {
  Uint8List? imagen,
  required String vacio,
  required bool Function() cancelado,
  required VoidCallback cerrar,
}) async {
  try {
    final cats = await repo.categoriasVisibles();
    final items = await extraerGastos(texto, cats, imagen: imagen);
    if (cancelado()) return null;
    if (items.isEmpty) throw IaError(vacio);
    if (imagen != null) {
      for (final m in items) {
        m.deFoto = true;
      }
    }
    cerrar();
    if (padre.mounted) abrirRevision(padre, items, cats);
    return null;
  } on IaError catch (e) {
    return cancelado() ? null : e.mensaje;
  }
}

/// "La IA está pensando": recibo, texto y voz comparten este estado.
class EstadoIa extends StatelessWidget {
  const EstadoIa({super.key, required this.mensaje, required this.onCancelar, this.miniatura});
  final String mensaje;
  final VoidCallback onCancelar;
  final Uint8List? miniatura;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (miniatura != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(Radios.md),
          child: Image.memory(miniatura!, height: 160, fit: BoxFit.cover),
        ),
        const SizedBox(height: Espacio.lg),
      ],
      Text(mensaje, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: Espacio.md),
      const LinearProgressIndicator(),
      const SizedBox(height: Espacio.sm),
      TextButton(onPressed: onCancelar, child: const Text('Cancelar')),
    ]);
  }
}
