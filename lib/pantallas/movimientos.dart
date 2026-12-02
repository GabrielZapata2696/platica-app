import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../dominio/iconos.dart';
import '../dominio/moneda.dart';
import 'captura_rapida.dart';

/// Lista de movimientos agrupada por día, con encabezado por mes y filtro (RF-04).
class Movimientos extends StatefulWidget {
  const Movimientos({super.key});

  @override
  State<Movimientos> createState() => _MovimientosState();
}

class _MovimientosState extends State<Movimientos> {
  String? _tipo; // null = todos
  int? _categoriaId; // null = todas

  bool get _hayFiltro => _tipo != null || _categoriaId != null;

  Future<void> _filtrar(List<Categoria> cats) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setHoja) {
          void cambiar(VoidCallback f) {
            setState(f);
            setHoja(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Filtrar', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  const Text('Tipo'),
                  Wrap(spacing: 8, children: [
                    for (final t in const [
                      (null, 'Todos'),
                      ('gasto', 'Gastos'),
                      ('ingreso', 'Ingresos'),
                      ('ahorro', 'Ahorros'),
                    ])
                      ChoiceChip(
                        label: Text(t.$2),
                        selected: _tipo == t.$1,
                        onSelected: (_) => cambiar(() => _tipo = t.$1),
                      ),
                  ]),
                  const SizedBox(height: 12),
                  const Text('Categoría'),
                  Wrap(spacing: 8, children: [
                    ChoiceChip(
                      label: const Text('Todas'),
                      selected: _categoriaId == null,
                      onSelected: (_) => cambiar(() => _categoriaId = null),
                    ),
                    for (final c in cats)
                      ChoiceChip(
                        avatar: Icon(iconos[c.icono], size: 16, color: Color(c.color)),
                        label: Text(c.nombre),
                        selected: _categoriaId == c.id,
                        onSelected: (_) => cambiar(() => _categoriaId = c.id),
                      ),
                  ]),
                  if (_hayFiltro)
                    TextButton(
                      onPressed: () => cambiar(() {
                        _tipo = null;
                        _categoriaId = null;
                      }),
                      child: const Text('Quitar filtros'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Categoria>>(
      stream: db.select(db.categorias).watch(),
      builder: (context, cs) {
        final listaCats = cs.data ?? const <Categoria>[];
        final cats = {for (final c in listaCats) c.id: c};
        return StreamBuilder<List<Gasto>>(
          stream: (db.select(db.gastos)..orderBy([(g) => OrderingTerm.desc(g.fecha)])).watch(),
          builder: (context, gs) {
            final todos = gs.data ?? const <Gasto>[];
            final gastos = todos
                .where((g) =>
                    (_tipo == null || g.tipo == _tipo) &&
                    (_categoriaId == null || g.categoriaId == _categoriaId))
                .toList();
            final filas = <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
                child: Row(children: [
                  Expanded(
                    child: Text('Movimientos', style: Theme.of(context).textTheme.headlineSmall),
                  ),
                  IconButton(
                    onPressed: () => _filtrar(listaCats.where((c) => !c.oculta).toList()),
                    tooltip: 'Filtrar',
                    icon: Badge(isLabelVisible: _hayFiltro, child: const Icon(Icons.filter_list)),
                  ),
                ]),
              ),
            ];
            if (todos.isEmpty) {
              filas.add(const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Aún no hay movimientos. Toca + para anotar uno.')),
              ));
            } else if (gastos.isEmpty) {
              filas.add(const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Ningún movimiento coincide con el filtro.')),
              ));
            }
            DateTime? mesPrev;
            DateTime? diaPrev;
            for (final g in gastos) {
              final dia = DateUtils.dateOnly(g.fecha);
              if (mesPrev == null || g.fecha.year != mesPrev.year || g.fecha.month != mesPrev.month) {
                filas.add(Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Text(
                    DateFormat('MMMM y', 'es_CO').format(g.fecha).toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ));
                mesPrev = g.fecha;
              }
              filas.add(_Fila(g: g, cat: cats[g.categoriaId], primeroDelDia: dia != diaPrev));
              diaPrev = dia;
            }
            // ponytail: ListView con todos los hijos; pasar a ListView.builder si hay miles de movimientos
            return ListView(children: [...filas, const SizedBox(height: 88)]);
          },
        );
      },
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.g, required this.cat, required this.primeroDelDia});
  final Gasto g;
  final Categoria? cat;
  final bool primeroDelDia;

  String get _etiquetaDia {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final dia = DateUtils.dateOnly(g.fecha);
    if (dia == hoy) return 'HOY';
    if (dia == hoy.subtract(const Duration(days: 1))) return 'AYER';
    return DateFormat.E('es_CO').format(g.fecha).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esGasto = g.tipo == 'gasto';
    final color = switch (g.tipo) {
      'ingreso' => Colors.green.shade700,
      'ahorro' => Colors.blue.shade700,
      _ => tema.colorScheme.onSurface,
    };
    final monto =
        '${esGasto ? '' : g.tipo == 'ingreso' ? '+ ' : '→ '}${formatear(g.montoOriginal, g.moneda)}';
    final detalle = [
      cat?.nombre ?? (g.tipo == 'ingreso' ? 'Ingreso' : 'Ahorro'),
      DateFormat.Hm().format(g.fecha),
      if (g.ignorado) 'Ignorado',
    ].join(' · ');

    return InkWell(
      onTap: () => abrirCaptura(context, editar: g),
      child: Opacity(
        opacity: g.ignorado ? 0.45 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: primeroDelDia
                    ? Column(children: [
                        Text('${g.fecha.day}', style: tema.textTheme.titleMedium),
                        Text(_etiquetaDia, style: tema.textTheme.labelSmall),
                      ])
                    : null,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.descripcion, style: tema.textTheme.bodyLarge),
                    Row(children: [
                      if (cat != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(iconos[cat!.icono], size: 14, color: Color(cat!.color)),
                        ),
                      Text(detalle, style: tema.textTheme.bodySmall),
                    ]),
                  ],
                ),
              ),
              Text(monto,
                  style: tema.textTheme.bodyLarge?.copyWith(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
