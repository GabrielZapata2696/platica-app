import 'package:flutter/material.dart';

import '../data/repositorio.dart';
import '../ia/extraer_gastos.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import '../util/haptica.dart';

/// Cuenta: dos secciones. Perfil (nombre, con botón Guardar) e Inteligencia artificial (clave de Gemini).
class Cuenta extends StatefulWidget {
  const Cuenta({super.key});

  @override
  State<Cuenta> createState() => _CuentaState();
}

class _CuentaState extends State<Cuenta> {
  final _clave = TextEditingController();
  final _nombre = TextEditingController();
  bool _hayClave = false;
  String _guardado = ''; // nombre tal como está en la base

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
    final n = await repo.leerAjuste('nombre') ?? '';
    if (!mounted) return;
    setState(() {
      _hayClave = k != null && k.isNotEmpty;
      // Si hay cambios sin guardar no se pisan; solo se actualiza la referencia.
      if (_nombre.text.trim() == _guardado) _nombre.text = n;
      _guardado = n;
    });
  }

  Future<void> _guardarNombre() async {
    final n = _nombre.text.trim();
    await repo.guardarAjuste('nombre', n);
    if (!mounted) return;
    Haptica.confirmar();
    setState(() => _guardado = n);
    _aviso('Perfil guardado.');
  }

  void _aviso(String t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t)));

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListView(
      padding: Espacio.pagina,
      children: [
        Text('Cuenta', style: tema.textTheme.headlineSmall),
        const SizedBox(height: Espacio.xl),
        _Seccion(
          titulo: 'Perfil',
          children: [
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Tu nombre (para el saludo)'),
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: Espacio.md),
            ListenableBuilder(
              listenable: _nombre,
              builder: (_, _) {
                final cambios = _nombre.text.trim() != _guardado;
                return Row(children: [
                  FilledButton(
                    onPressed: cambios ? _guardarNombre : null,
                    child: const Text('Guardar cambios'),
                  ),
                  if (cambios) ...[
                    const SizedBox(width: Espacio.md),
                    Text('Sin guardar', style: tema.textTheme.bodySmall),
                  ],
                ]);
              },
            ),
          ],
        ),
        const SizedBox(height: Espacio.lg),
        _Seccion(
          titulo: 'Inteligencia artificial',
          children: [
            Text('Clave de Gemini', style: tema.textTheme.titleSmall),
            const SizedBox(height: Espacio.xs),
            Text(
              _hayClave ? 'Configurada ✓' : 'Falta. Sin ella no funcionan la voz ni el texto libre.',
              style: tema.textTheme.bodyMedium?.copyWith(
                  color: _hayClave ? context.dinero.ok : tema.colorScheme.error),
            ),
            const SizedBox(height: Espacio.sm),
            Text(
              'Crea una clave gratis en aistudio.google.com/apikey y pégala aquí. '
              'Se guarda cifrada en este teléfono. En el nivel gratuito Google puede usar lo '
              'que envíes para mejorar sus productos: no dictes datos sensibles.',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: Espacio.md),
            TextField(
              controller: _clave,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Pega la clave'),
            ),
            const SizedBox(height: Espacio.md),
            Row(children: [
              FilledButton(
                onPressed: () async {
                  if (_clave.text.trim().isEmpty) return;
                  await guardarClave(_clave.text);
                  Haptica.confirmar();
                  _clave.clear();
                  await _cargar();
                  _aviso('Clave guardada.');
                },
                child: const Text('Guardar clave'),
              ),
              const SizedBox(width: Espacio.md),
              if (_hayClave)
                TextButton(
                  onPressed: () async {
                    await borrarClave();
                    Haptica.alerta();
                    await _cargar();
                    _aviso('Clave eliminada.');
                  },
                  child: const Text('Quitar'),
                ),
            ]),
          ],
        ),
      ],
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.children});
  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Espacio.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Espacio.md),
            ...children,
          ]),
        ),
      );
}
