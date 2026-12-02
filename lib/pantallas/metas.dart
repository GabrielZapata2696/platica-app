import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import '../dominio/moneda.dart';

/// Metas de ahorro: cada una con lo que quieres apartar al mes (RF-09).
Future<void> abrirMetas(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _Metas(),
    );

class _Metas extends StatelessWidget {
  const _Metas();

  Future<void> _editar(BuildContext context, {Meta? meta}) async {
    final nombre = TextEditingController(text: meta?.nombre ?? '');
    final aporte = TextEditingController(text: meta == null ? '' : '${meta.aporteMensual}');
    final guardar = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(meta == null ? 'Nueva meta' : 'Editar meta'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: nombre,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nombre (ej: Viaje, Fondo de emergencia)'),
          ),
          TextField(
            controller: aporte,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Cuánto apartar al mes', prefixText: r'$ '),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Guardar')),
        ],
      ),
    );
    final n = nombre.text.trim();
    final a = int.tryParse(aporte.text) ?? 0;
    nombre.dispose();
    aporte.dispose();
    if (guardar != true || n.isEmpty || a <= 0) return;
    if (meta == null) {
      await db.into(db.metas).insert(MetasCompanion.insert(nombre: n, aporteMensual: a));
    } else {
      await db.update(db.metas).replace(meta.copyWith(nombre: n, aporteMensual: a));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: StreamBuilder<List<Meta>>(
        stream: db.select(db.metas).watch(),
        builder: (context, snap) {
          final metas = snap.data ?? const <Meta>[];
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Metas de ahorro', style: tema.textTheme.titleLarge),
              Text('Lo que quieres apartar cada mes. Registra el ahorro como un movimiento de tipo Ahorro.',
                  style: tema.textTheme.bodySmall),
              const SizedBox(height: 8),
              if (metas.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('Aún no tienes metas.')),
                ),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  for (final m in metas)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(m.nombre),
                      subtitle: Text('${formatear(m.aporteMensual, 'COP')} al mes'),
                      onTap: () => _editar(context, meta: m),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Borrar meta',
                        onPressed: () =>
                            (db.delete(db.metas)..where((x) => x.id.equals(m.id))).go(),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => _editar(context),
                icon: const Icon(Icons.add),
                label: const Text('Nueva meta'),
              ),
            ],
          );
        },
      ),
    );
  }
}
