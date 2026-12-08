import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../dominio/iconos.dart';
import '../dominio/moneda.dart';
import '../tema/espacio.dart';
import '../util/haptica.dart';
import '../widgets/campo_monto.dart';
import '../widgets/estados.dart';
import '../widgets/icono_categoria.dart';

/// Editor de categorías y de sus topes mensuales (RF-08, RF-10).
Future<void> abrirCategorias(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const _Categorias()));

class _Categorias extends StatefulWidget {
  const _Categorias();

  @override
  State<_Categorias> createState() => _CategoriasState();
}

class _CategoriasState extends State<_Categorias> {
  final _stream = repo.watchCategorias();

  Future<void> _reordenar(List<Categoria> lista, int de, int a) {
    final l = List.of(lista);
    l.insert(a, l.removeAt(de));
    return repo.reordenarCategorias(l);
  }

  Future<void> _editar(BuildContext context, int siguienteOrden, {Categoria? cat}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _EditorCategoria(cat: cat, siguienteOrden: siguienteOrden),
      ));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Categoria>>(
      stream: _stream,
      builder: (context, snap) {
        final lista = snap.data ?? const <Categoria>[];
        return Scaffold(
          appBar: AppBar(title: const Text('Categorías y presupuestos')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _editar(context, lista.length),
            icon: const Icon(Icons.add),
            label: const Text('Nueva categoría'),
          ),
          body: snap.hasError
              ? const EstadoError()
              : ReorderableListView.builder(
                  padding: const EdgeInsets.only(bottom: Espacio.finDeLista),
                  itemCount: lista.length,
                  onReorderItem: (de, a) => _reordenar(lista, de, a),
                  itemBuilder: (context, i) {
                    final c = lista[i];
                    return ListTile(
                      key: ValueKey(c.id),
                      leading: IconoCategoria(c),
                      title: Text(c.nombre + (c.oculta ? ' (oculta)' : '')),
                      subtitle: Text(c.topeMensual == null
                          ? 'Sin tope'
                          : 'Tope: ${formatear(c.topeMensual!, 'COP')} al mes'),
                      onTap: () => _editar(context, lista.length, cat: c),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _EditorCategoria extends StatefulWidget {
  const _EditorCategoria({required this.cat, required this.siguienteOrden});
  final Categoria? cat;
  final int siguienteOrden;

  @override
  State<_EditorCategoria> createState() => _EditorCategoriaState();
}

class _EditorCategoriaState extends State<_EditorCategoria> {
  late final _nombre = TextEditingController(text: widget.cat?.nombre ?? '');
  late final _tope = TextEditingController(text: widget.cat?.topeMensual?.toString() ?? '');
  late var _icono = widget.cat?.icono ?? 'more_horiz';
  late var _color = widget.cat?.color ?? coloresCategoria.first;
  late var _oculta = widget.cat?.oculta ?? false;

  @override
  void dispose() {
    _nombre.dispose();
    _tope.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final n = _nombre.text.trim();
    if (n.isEmpty) return;
    final t = int.tryParse(_tope.text);
    final tope = (t == null || t <= 0) ? null : t;
    final cat = widget.cat;
    if (cat == null) {
      await repo.crearCategoria(CategoriasCompanion.insert(
        nombre: n,
        icono: _icono,
        color: _color,
        orden: widget.siguienteOrden,
        topeMensual: Value(tope),
      ));
    } else {
      await repo.actualizarCategoria(cat.copyWith(
        nombre: n,
        icono: _icono,
        color: _color,
        oculta: _oculta,
        topeMensual: Value(tope),
      ));
    }
    Haptica.confirmar();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final brillo = Theme.brightnessOf(context);
    final color = colorCategoria(_color, brillo);
    return Scaffold(
      appBar: AppBar(title: Text(widget.cat == null ? 'Nueva categoría' : 'Editar categoría')),
      body: ListView(padding: Espacio.pagina, children: [
        TextField(
          controller: _nombre,
          autofocus: widget.cat == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nombre'),
        ),
        const SizedBox(height: Espacio.lg),
        CampoMonto(
          controller: _tope,
          moneda: 'COP',
          helperText: 'Tope mensual (opcional). Te avisamos en rojo cuando te pasas',
        ),
        const SizedBox(height: Espacio.xl),
        Text('Ícono', style: tema.textTheme.titleSmall),
        const SizedBox(height: Espacio.sm),
        GridView.count(
          crossAxisCount: 6,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: Espacio.sm,
          crossAxisSpacing: Espacio.sm,
          children: [
            for (final (i, e) in iconos.entries.indexed)
              Semantics(
                label: 'Ícono ${i + 1}',
                selected: _icono == e.key,
                button: true,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _icono = e.key),
                  child: Ink(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _icono == e.key ? color.withValues(alpha: 0.2) : null,
                      border: _icono == e.key ? Border.all(color: color, width: 2) : null,
                    ),
                    child: Icon(e.value, color: color),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Espacio.xl),
        Text('Color', style: tema.textTheme.titleSmall),
        const SizedBox(height: Espacio.sm),
        Wrap(spacing: Espacio.md, runSpacing: Espacio.md, children: [
          for (final c in coloresCategoria)
            Semantics(
              label: 'Color ${coloresCategoria.indexOf(c) + 1}',
              selected: _color == c,
              button: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => _color = c),
                child: Ink(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: colorCategoria(c, brillo)),
                  child: _color == c ? Icon(Icons.check, color: tema.colorScheme.surface) : null,
                ),
              ),
            ),
        ]),
        if (widget.cat != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ocultar'),
            subtitle: const Text('No aparece al anotar; conserva su historial'),
            value: _oculta,
            onChanged: (v) => setState(() => _oculta = v),
          ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: Espacio.pagina,
          child: FilledButton(onPressed: _guardar, child: const Text('Guardar')),
        ),
      ),
    );
  }
}
