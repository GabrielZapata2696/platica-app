import 'package:flutter/material.dart';

import '../data/db.dart';
import '../ia/extraer_gastos.dart';

/// Cuenta (versión mínima de RF-14): nombre para el saludo y clave de Gemini.
class Cuenta extends StatefulWidget {
  const Cuenta({super.key});

  @override
  State<Cuenta> createState() => _CuentaState();
}

class _CuentaState extends State<Cuenta> {
  final _clave = TextEditingController();
  final _nombre = TextEditingController();
  bool _hayClave = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _clave.dispose();
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final k = await leerClave();
    final n = await db.leerAjuste('nombre');
    if (!mounted) return;
    setState(() {
      _hayClave = k != null && k.isNotEmpty;
      _nombre.text = n ?? '';
    });
  }

  void _aviso(String t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t)));

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Cuenta', style: tema.textTheme.headlineSmall),
        const SizedBox(height: 20),
        TextField(
          controller: _nombre,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Tu nombre (para el saludo)'),
          onChanged: (v) => db.guardarAjuste('nombre', v.trim()), // se guarda al escribir
        ),
        const SizedBox(height: 28),
        Text('Clave de Gemini', style: tema.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          _hayClave ? 'Configurada ✓' : 'Falta. Sin ella no funcionan la voz ni el texto libre.',
          style: tema.textTheme.bodyMedium?.copyWith(
              color: _hayClave ? Colors.green.shade700 : tema.colorScheme.error),
        ),
        const SizedBox(height: 8),
        Text(
          'Crea una clave gratis en aistudio.google.com/apikey y pégala aquí. '
          'Se guarda cifrada en este teléfono. En el nivel gratuito Google puede usar lo '
          'que envíes para mejorar sus productos: no dictes datos sensibles.',
          style: tema.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _clave,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
              border: OutlineInputBorder(), labelText: 'Pega la clave'),
        ),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton(
            onPressed: () async {
              if (_clave.text.trim().isEmpty) return;
              await guardarClave(_clave.text);
              _clave.clear();
              await _cargar();
              _aviso('Clave guardada.');
            },
            child: const Text('Guardar clave'),
          ),
          const SizedBox(width: 12),
          if (_hayClave)
            TextButton(
              onPressed: () async {
                await borrarClave();
                await _cargar();
                _aviso('Clave eliminada.');
              },
              child: const Text('Quitar'),
            ),
        ]),
      ],
    );
  }
}
