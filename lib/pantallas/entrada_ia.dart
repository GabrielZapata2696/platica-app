import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../data/db.dart';
import '../ia/extraer_gastos.dart';
import 'revision.dart';

/// Hoja para escribir libremente los gastos (teclado de la barra de captura).
Future<void> abrirTexto(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _HojaTexto(padre: context),
    );

/// Hoja que escucha, transcribe y manda a la IA (micrófono de la barra de captura).
Future<void> abrirDictado(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _HojaVoz(padre: context),
    );

class _Resultado {
  _Resultado(this.items, this.categorias);
  final List<MovimientoPropuesto> items;
  final List<Categoria> categorias;
}

Future<List<Categoria>> _categoriasVisibles() => (db.select(db.categorias)
      ..where((c) => c.oculta.equals(false))
      ..orderBy([(c) => OrderingTerm.asc(c.orden)]))
    .get();

/// Foto del recibo (cámara o galería) → la IA lee monto y comercio → revisión (RF-03).
Future<void> abrirRecibo(BuildContext context) async {
  final fuente = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_camera),
          title: const Text('Tomar foto del recibo'),
          onTap: () => Navigator.pop(sheet, ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library),
          title: const Text('Elegir de la galería'),
          onTap: () => Navigator.pop(sheet, ImageSource.gallery),
        ),
      ]),
    ),
  );
  if (fuente == null || !context.mounted || !await _aceptoAviso(context)) return;

  // Se reduce a 1600 px y calidad 80: basta para leer un recibo y sube rápido.
  final foto = await ImagePicker().pickImage(source: fuente, maxWidth: 1600, imageQuality: 80);
  if (foto == null || !context.mounted) return;
  final bytes = await foto.readAsBytes();
  if (!context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(children: [
          CircularProgressIndicator(),
          SizedBox(width: 20),
          Text('Leyendo el recibo…'),
        ]),
      ),
    ),
  );
  try {
    final cats = await _categoriasVisibles();
    final items = await extraerGastos('', cats, imagen: bytes);
    if (items.isEmpty) throw IaError('No pude leer ningún gasto en esa foto. Prueba con otra o anótalo a mano.');
    for (final m in items) {
      m.deFoto = true;
    }
    if (!context.mounted) return;
    Navigator.pop(context); // cierra "Leyendo…"
    abrirRevision(context, items, cats);
  } on IaError catch (e) {
    if (!context.mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.mensaje)));
  }
}

/// Primera vez: avisa que la foto sale del teléfono hacia Google.
Future<bool> _aceptoAviso(BuildContext context) async {
  if (await db.leerAjuste('aviso_recibo') == '1') return true;
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Antes de leer tu recibo'),
      content: const Text(
        'La foto se envía a Google (Gemini) para leer el monto y el comercio. '
        'En el nivel gratuito Google puede usar lo que envíes.\n\n'
        'No fotografíes recibos con cédula, tarjeta completa o datos de salud.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Entendido')),
      ],
    ),
  );
  if (ok == true) await db.guardarAjuste('aviso_recibo', '1');
  return ok == true;
}

Future<_Resultado> _procesar(String texto) async {
  final cats = await _categoriasVisibles();
  final items = await extraerGastos(texto, cats);
  if (items.isEmpty) {
    throw IaError('No encontré ningún gasto en lo que dijiste. Intenta de nuevo.');
  }
  return _Resultado(items, cats);
}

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
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await _procesar(_texto.text);
      if (!mounted) return;
      Navigator.pop(context);
      if (widget.padre.mounted) abrirRevision(widget.padre, r.items, r.categorias);
    } on IaError catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = e.mensaje;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cuéntame tus gastos', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _texto,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Ej: ayer a las 9 gasté 20 mil en la cena y hoy 5 mil en un café',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _cargando || _texto.text.trim().isEmpty ? null : _enviar,
            child: _cargando
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Entender'),
          ),
        ],
      ),
    );
  }
}

class _HojaVoz extends StatefulWidget {
  const _HojaVoz({required this.padre});
  final BuildContext padre;

  @override
  State<_HojaVoz> createState() => _HojaVozState();
}

class _HojaVozState extends State<_HojaVoz> {
  final _stt = SpeechToText();
  String _texto = '';
  String? _error;
  bool _cargando = false;
  bool _escuchando = false;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  @override
  void dispose() {
    _stt.cancel();
    super.dispose();
  }

  Future<void> _iniciar() async {
    final ok = await _stt.initialize(
      onError: (e) {
        if (mounted && !_cargando) {
          setState(() => _error = 'No te escuché bien (${e.errorMsg}). Intenta de nuevo.');
        }
      },
      onStatus: (s) {
        if (mounted) setState(() => _escuchando = s == 'listening');
      },
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _error =
          'No pude usar el micrófono. Revisa el permiso de la app o escribe con el teclado.');
      return;
    }
    await _escuchar();
  }

  Future<void> _escuchar() async {
    setState(() {
      _error = null;
      _texto = '';
    });
    final locales = await _stt.locales();
    final es = locales.where((l) => l.localeId.replaceAll('-', '_').toLowerCase() == 'es_co').firstOrNull ??
        locales.where((l) => l.localeId.toLowerCase().startsWith('es')).firstOrNull;
    await _stt.listen(
      onResult: (r) {
        if (!mounted) return;
        setState(() => _texto = r.recognizedWords);
        if (r.finalResult && _texto.trim().isNotEmpty) _enviar();
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        localeId: es?.localeId,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _enviar() async {
    if (_cargando) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await _procesar(_texto);
      if (!mounted) return;
      Navigator.pop(context);
      if (widget.padre.mounted) abrirRevision(widget.padre, r.items, r.categorias);
    } on IaError catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = e.mensaje;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mic,
              size: 56, color: _escuchando ? tema.colorScheme.primary : tema.disabledColor),
          const SizedBox(height: 12),
          Text(
            _texto.isEmpty ? (_escuchando ? 'Escuchando… dime tus gastos' : '') : '«$_texto»',
            textAlign: TextAlign.center,
            style: tema.textTheme.titleMedium,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: tema.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          if (_cargando)
            const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Entendiendo…'),
            ])
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                if (_error != null && _texto.trim().isNotEmpty)
                  FilledButton(onPressed: _enviar, child: const Text('Reintentar'))
                else if (_error != null)
                  FilledButton(onPressed: _escuchar, child: const Text('Hablar de nuevo'))
                else
                  FilledButton(onPressed: _stt.stop, child: const Text('Listo')),
              ],
            ),
        ],
      ),
    );
  }
}
