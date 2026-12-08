import 'package:flutter/material.dart';

import '../tema/espacio.dart';
import '../widgets/hoja.dart';
import 'estado_ia.dart';

/// Hoja para escribir libremente los gastos (teclado de la barra de captura).
Future<void> abrirTexto(BuildContext context) =>
    mostrarHoja<void>(context, (_) => _HojaTexto(padre: context));

class _HojaTexto extends StatefulWidget {
  const _HojaTexto({required this.padre});
  final BuildContext padre;

  @override
  State<_HojaTexto> createState() => _HojaTextoState();
}

class _HojaTextoState extends State<_HojaTexto> {
  final _texto = TextEditingController();
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_texto.text.trim().isEmpty || _cargando) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    final error = await procesarYRevisar(
      widget.padre,
      _texto.text,
      vacio: 'No encontré ningún gasto en lo que escribiste. Intenta de nuevo.',
      cancelado: () => !mounted,
      cerrar: () => Navigator.pop(context),
    );
    if (mounted && error != null) {
      setState(() {
        _cargando = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HojaBase(
      child: _cargando
          ? EstadoIa(mensaje: 'Entendiendo…', onCancelar: () => Navigator.pop(context))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cuéntame tus gastos', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: Espacio.md),
                TextField(
                  controller: _texto,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  decoration: const InputDecoration(
                    hintText: 'Ej: ayer a las 9 gasté 20 mil en la cena y hoy 5 mil en un café',
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _enviar(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: Espacio.sm),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: Espacio.md),
                FilledButton(
                  onPressed: _texto.text.trim().isEmpty ? null : _enviar,
                  child: const Text('Entender'),
                ),
              ],
            ),
    );
  }
}
