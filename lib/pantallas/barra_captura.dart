import 'package:flutter/material.dart';

import 'captura_rapida.dart';
import 'entrada_ia.dart';

/// Barra de captura persistente sobre la navegación (RF-06).
class BarraCaptura extends StatelessWidget {
  const BarraCaptura({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(28),
        color: tema.colorScheme.surfaceContainerHigh,
        child: Row(
          children: [
            IconButton(
              onPressed: () => abrirDictado(context),
              icon: const Icon(Icons.mic),
              tooltip: 'Dictar un gasto',
            ),
            Expanded(
              child: InkWell(
                onTap: () => abrirDictado(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text('dicta un gasto', style: tema.textTheme.bodyMedium),
                ),
              ),
            ),
            IconButton(
              onPressed: () => abrirTexto(context),
              icon: const Icon(Icons.keyboard),
              tooltip: 'Escribir varios gastos',
            ),
            IconButton(
              onPressed: () => abrirRecibo(context),
              icon: const Icon(Icons.document_scanner),
              tooltip: 'Foto de un recibo',
            ),
            IconButton(
              onPressed: () => abrirCaptura(context),
              icon: const Icon(Icons.add),
              tooltip: 'Nuevo movimiento',
            ),
          ],
        ),
      ),
    );
  }
}
