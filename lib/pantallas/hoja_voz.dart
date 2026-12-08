import 'package:flutter/material.dart';

import '../ia/servicio_voz.dart';
import '../tema/espacio.dart';
import '../util/haptica.dart';
import '../widgets/hoja.dart';
import 'estado_ia.dart';
import 'hoja_texto.dart';

/// Hoja que escucha, transcribe y manda a la IA (micrófono de la barra de captura).
Future<void> abrirDictado(BuildContext context) =>
    mostrarHoja<void>(context, (_) => _HojaVoz(padre: context));

class _HojaVoz extends StatefulWidget {
  const _HojaVoz({required this.padre});
  final BuildContext padre;

  @override
  State<_HojaVoz> createState() => _HojaVozState();
}

class _HojaVozState extends State<_HojaVoz> {
  final _voz = ServicioVoz();
  String _texto = '';
  String? _error;
  bool _sinMicrofono = false;
  bool _cargando = false;
  bool _escuchando = false;
  double _nivel = 0; // 0..1

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  @override
  void dispose() {
    _voz.cancelar();
    super.dispose();
  }

  Future<void> _iniciar() async {
    final ok = await _voz.iniciar(
      onError: (_) {
        if (mounted && !_cargando) {
          setState(() => _error = 'No te escuché bien. Intenta de nuevo.');
        }
      },
      onEscuchando: (v) {
        if (!mounted) return;
        if (_escuchando && !v) Haptica.seleccion();
        setState(() {
          _escuchando = v;
          if (!v) _nivel = 0;
        });
      },
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _sinMicrofono = true;
        _error =
            'No pude usar el micrófono. Revisa el permiso de la app o escribe con el teclado.';
      });
      return;
    }
    await _escuchar();
  }

  Future<void> _escuchar() async {
    setState(() {
      _error = null;
      _texto = '';
    });
    Haptica.seleccion();
    await _voz.escuchar(
      onTexto: (t, fin) {
        if (!mounted) return;
        setState(() => _texto = t);
        if (fin && t.trim().isNotEmpty) _enviar();
      },
      // Android entrega ~-2..10 dB.
      onNivel: (n) {
        if (mounted) setState(() => _nivel = ((n + 2) / 12).clamp(0.0, 1.0));
      },
    );
  }

  Future<void> _enviar() async {
    if (_cargando) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    final error = await procesarYRevisar(
      widget.padre,
      _texto,
      vacio: 'No encontré ningún gasto en lo que dijiste. Intenta de nuevo.',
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

  void _escribirEnSuLugar() {
    final padre = widget.padre;
    Navigator.pop(context);
    if (padre.mounted) abrirTexto(padre);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    if (_cargando) {
      return HojaBase(
        child: EstadoIa(
          mensaje: 'Entendiendo «$_texto»…',
          onCancelar: () => Navigator.pop(context),
        ),
      );
    }
    final aro = 72 + 48 * _nivel;
    return HojaBase(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 120,
            child: Center(
              child: Semantics(
                label: _escuchando ? 'Escuchando' : 'Micrófono apagado',
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: aro,
                  height: aro,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tema.colorScheme.primary.withValues(
                      alpha: _escuchando ? 0.15 : 0.05,
                    ),
                  ),
                  child: Icon(
                    Icons.mic,
                    size: 48,
                    color: _escuchando
                        ? tema.colorScheme.primary
                        : tema.disabledColor,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: Espacio.md),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Text(
              _texto.isEmpty
                  ? (_escuchando ? 'Escuchando… dime tus gastos' : '')
                  : '«$_texto»',
              key: ValueKey(_texto.isEmpty ? _escuchando : _texto),
              textAlign: TextAlign.center,
              style: tema.textTheme.titleMedium,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: Espacio.sm),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: tema.colorScheme.error),
            ),
          ],
          const SizedBox(height: Espacio.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              if (_sinMicrofono)
                FilledButton(
                  onPressed: _escribirEnSuLugar,
                  child: const Text('Escribir en su lugar'),
                )
              else if (_error != null && _texto.trim().isNotEmpty)
                FilledButton(
                  onPressed: _enviar,
                  child: const Text('Reintentar'),
                )
              else if (_error != null)
                FilledButton(
                  onPressed: _escuchar,
                  child: const Text('Hablar de nuevo'),
                )
              else
                FilledButton(
                  onPressed: _voz.detener,
                  child: const Text('Listo'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
