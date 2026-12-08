import 'package:flutter/material.dart';

import '../tema/espacio.dart';
import '../tema/tema.dart';
import 'captura_rapida.dart';
import 'entrada_ia.dart';

/// Barra de captura persistente sobre la navegación (RF-06). `visible` la oculta al bajar el scroll.
class BarraCaptura extends StatelessWidget {
  const BarraCaptura({super.key, this.visible = true});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: visible
          ? Padding(
              padding: const EdgeInsets.fromLTRB(Espacio.md, Espacio.xs, Espacio.md, Espacio.sm),
              child: Material(
                elevation: 0,
                color: tema.colorScheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radios.lg),
                  side: BorderSide(color: tema.colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => abrirDictado(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Espacio.lg, vertical: Espacio.md),
                        child: Row(children: [
                          const Icon(Icons.mic),
                          const SizedBox(width: Espacio.md),
                          Text('Dicta un gasto', style: tema.textTheme.bodyMedium),
                        ]),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => abrirCaptura(context),
                    icon: const Icon(Icons.add),
                    tooltip: 'Nuevo movimiento',
                  ),
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'Más formas de agregar',
                    onSelected: (f) => f(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: () => abrirTexto(context),
                        child: const Text('Escribir varios gastos'),
                      ),
                      PopupMenuItem(
                        value: () => abrirRecibo(context),
                        child: const Text('Foto de un recibo'),
                      ),
                    ],
                  ),
                ]),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
