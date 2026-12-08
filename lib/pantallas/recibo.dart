import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/repositorio.dart';
import '../widgets/hoja.dart';
import 'estado_ia.dart';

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
  await mostrarHoja<void>(context, (_) => _HojaRecibo(padre: context, bytes: bytes));
}

/// Primera vez: avisa que la foto sale del teléfono hacia Google.
Future<bool> _aceptoAviso(BuildContext context) async {
  if (await repo.leerAjuste('aviso_recibo') == '1') return true;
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
  if (ok == true) await repo.guardarAjuste('aviso_recibo', '1');
  return ok == true;
}

class _HojaRecibo extends StatefulWidget {
  const _HojaRecibo({required this.padre, required this.bytes});
  final BuildContext padre;
  final Uint8List bytes;

  @override
  State<_HojaRecibo> createState() => _HojaReciboState();
}

class _HojaReciboState extends State<_HojaRecibo> {
  @override
  void initState() {
    super.initState();
    _leer();
  }

  Future<void> _leer() async {
    final error = await procesarYRevisar(
      widget.padre,
      '',
      imagen: widget.bytes,
      vacio: 'No pude leer ningún gasto en esa foto. Prueba con otra o anótalo a mano.',
      cancelado: () => !mounted,
      cerrar: () => Navigator.pop(context),
    );
    if (error == null || !mounted) return;
    final padre = widget.padre;
    Navigator.pop(context);
    if (padre.mounted) {
      ScaffoldMessenger.of(padre)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) => HojaBase(
        child: EstadoIa(
          mensaje: 'Leyendo el recibo…',
          miniatura: widget.bytes,
          onCancelar: () => Navigator.pop(context),
        ),
      );
}
