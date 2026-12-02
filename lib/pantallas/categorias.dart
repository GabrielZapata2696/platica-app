import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import '../dominio/iconos.dart';
import '../dominio/moneda.dart';

/// Editor de categorías y de sus topes mensuales (RF-08, RF-10).
Future<void> abrirCategorias(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const _Categorias()));

class _Categorias extends StatelessWidget {
  const _Categorias();

  Future<void> _reordenar(List<Categoria> lista, int de, int a) async {
    final l = List.of(lista);
    if (a > de) a -= 1;
    l.insert(a, l.removeAt(de));
    await db.batch((b) {
      for (var i = 0; i < l.length; i++) {
        b.update(db.categorias, CategoriasCompanion(orden: Value(i)),
            where: (c) => c.id.equals(l[i].id));
      }
    });
  }

  Future<void> _editar(BuildContext context, int siguienteOrden, {Categoria? cat}) async {
    final nombre = TextEditingController(text: cat?.nombre ?? '');
    final tope = TextEditingController(text: cat?.topeMensual?.toString() ?? '');
    var icono = cat?.icono ?? 'more_horiz';
    var color = cat?.color ?? coloresCategoria.first;
    var oculta = cat?.oculta ?? false;
    final guardar = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (context, set) => AlertDialog(
          title: Text(cat == null ? 'Nueva categoría' : 'Editar categoría'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: nombre,
                autofocus: cat == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              TextField(
                controller: tope,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Tope mensual (opcional)',
                  prefixText: r'$ ',
                  helperText: 'Te avisamos en rojo cuando te pasas',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 4, runSpacing: 4, children: [
                for (final e in iconos.entries)
                  IconButton(
                    isSelected: icono == e.key,
                    style: IconButton.styleFrom(
                      backgroundColor: icono == e.key ? Color(color).withValues(alpha: 0.2) : null,
                    ),
                    icon: Icon(e.value, color: Color(color)),
                    onPressed: () => set(() => icono = e.key),
                  ),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in coloresCategoria)
                  GestureDetector(
                    onTap: () => set(() => color = c),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Color(c),
                      child: color == c ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                    ),
                  ),
              ]),
              if (cat != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ocultar'),
                  subtitle: const Text('No aparece al anotar; conserva su historial'),
                  value: oculta,
                  onChanged: (v) => set(() => oculta = v),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );
    final n = nombre.text.trim();
    final t = int.tryParse(tope.text);
    nombre.dispose();
    tope.dispose();
    if (guardar != true || n.isEmpty) return;
    final topeValue = (t == null || t <= 0) ? null : t;
    if (cat == null) {
      await db.into(db.categorias).insert(CategoriasCompanion.insert(
            nombre: n,
            icono: icono,
            color: color,
            orden: siguienteOrden,
            topeMensual: Value(topeValue),
          ));
    } else {
      await db.update(db.categorias).replace(cat.copyWith(
            nombre: n,
            icono: icono,
            color: color,
            oculta: oculta,
            topeMensual: Value(topeValue),
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Categoria>>(
      stream: (db.select(db.categorias)..orderBy([(c) => OrderingTerm.asc(c.orden)])).watch(),
      builder: (context, snap) {
        final lista = snap.data ?? const <Categoria>[];
        return Scaffold(
          appBar: AppBar(title: const Text('Categorías y presupuestos')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _editar(context, lista.length),
            icon: const Icon(Icons.add),
            label: const Text('Nueva categoría'),
          ),
          body: ReorderableListView.builder(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: lista.length,
            onReorder: (de, a) => _reordenar(lista, de, a),
            itemBuilder: (context, i) {
              final c = lista[i];
              return ListTile(
                key: ValueKey(c.id),
                leading: Icon(iconos[c.icono] ?? Icons.more_horiz, color: Color(c.color)),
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
