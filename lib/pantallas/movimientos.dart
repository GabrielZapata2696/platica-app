import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../dominio/agrupacion.dart';
import '../dominio/moneda.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import '../util/haptica.dart';
import '../widgets/estados.dart';
import '../widgets/hoja.dart';
import '../widgets/icono_categoria.dart';
import '../widgets/selector_categoria.dart';
import 'captura_rapida.dart';

/// Lista de movimientos agrupada por día (encabezado fijo con total) y con filtros (RF-04).
class Movimientos extends StatefulWidget {
  const Movimientos({super.key});

  @override
  State<Movimientos> createState() => _MovimientosState();
}

class _MovimientosState extends State<Movimientos> {
  final _cats = repo.watchCategorias();
  final _gastos = repo.watchGastos();
  String? _tipo; // null = todos
  int? _categoriaId; // null = todas

  void _quitarFiltros() => setState(() {
        _tipo = null;
        _categoriaId = null;
      });

  Future<void> _elegirCategoria(List<Categoria> cats) => mostrarHoja<void>(
        context,
        (ctx) => HojaBase(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Categoría', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: Espacio.md),
            SelectorCategoria(
              categorias: cats.where((c) => !c.oculta).toList(),
              seleccionada: _categoriaId,
              etiquetaTodas: 'Todas',
              onCambio: (id) {
                setState(() => _categoriaId = id);
                Navigator.pop(ctx);
              },
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return StreamBuilder<List<Categoria>>(
      stream: _cats,
      builder: (context, cs) {
        final listaCats = cs.data ?? const <Categoria>[];
        final cats = {for (final c in listaCats) c.id: c};
        return StreamBuilder<List<Gasto>>(
          stream: _gastos,
          builder: (context, gs) {
            final todos = gs.data ?? const <Gasto>[];
            final gastos = todos
                .where((g) =>
                    (_tipo == null || g.tipo == _tipo) &&
                    (_categoriaId == null || g.categoriaId == _categoriaId))
                .toList();
            final cargando = !gs.hasData && !gs.hasError;
            final nombreCat = cats[_categoriaId]?.nombre;
            return CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Espacio.xl, Espacio.lg, Espacio.sm, Espacio.xs),
                    child: Row(children: [
                      Expanded(child: Text('Movimientos', style: tema.textTheme.headlineSmall)),
                      IconButton(
                        onPressed: () => _elegirCategoria(listaCats),
                        tooltip: 'Filtrar por categoría',
                        icon: Badge(
                            isLabelVisible: _categoriaId != null, child: const Icon(Icons.filter_list)),
                      ),
                    ]),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: Espacio.lg),
                    child: Row(children: [
                      for (final t in const [
                        (null, 'Todos'),
                        ('gasto', 'Gastos'),
                        ('ingreso', 'Ingresos'),
                        ('ahorro', 'Ahorros'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: Espacio.sm),
                          child: FilterChip(
                            label: Text(t.$2),
                            selected: _tipo == t.$1,
                            onSelected: (_) {
                              Haptica.seleccion();
                              setState(() => _tipo = t.$1);
                            },
                          ),
                        ),
                      FilterChip(
                        avatar: const Icon(Icons.category_outlined, size: 18),
                        label: Text(nombreCat ?? 'Categoría'),
                        selected: _categoriaId != null,
                        onSelected: (_) => _elegirCategoria(listaCats),
                      ),
                    ]),
                  ),
                ]),
              ),
              if (gs.hasError)
                const SliverFillRemaining(hasScrollBody: false, child: EstadoError())
              else if (cargando)
                SliverList.builder(
                  itemCount: 6,
                  itemBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: Espacio.xl, vertical: Espacio.md),
                    child: Esqueleto(alto: 36),
                  ),
                )
              else if (todos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EstadoVacio(
                    icono: Icons.receipt_long_outlined,
                    titulo: 'Aún no hay movimientos',
                    accion: FilledButton(
                      onPressed: () => abrirCaptura(context),
                      child: const Text('Anotar un gasto'),
                    ),
                  ),
                )
              else if (gastos.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EstadoVacio(
                    icono: Icons.filter_alt_off_outlined,
                    titulo: 'Ningún movimiento coincide con el filtro',
                    accion: FilledButton.tonal(
                        onPressed: _quitarFiltros, child: const Text('Quitar filtros')),
                  ),
                )
              else
                for (final grupo in agruparPorDia(gastos))
                  SliverMainAxisGroup(slivers: [
                    PinnedHeaderSliver(child: _EncabezadoDia(grupo)),
                    SliverList.builder(
                      itemCount: grupo.items.length,
                      itemBuilder: (_, i) {
                        final g = grupo.items[i];
                        return _Fila(key: ValueKey(g.id), g: g, cat: cats[g.categoriaId]);
                      },
                    ),
                  ]),
              const SliverToBoxAdapter(child: SizedBox(height: Espacio.finDeLista)),
            ]);
          },
        );
      },
    );
  }
}

class _EncabezadoDia extends StatelessWidget {
  const _EncabezadoDia(this.grupo);
  final GrupoDia grupo;

  String get _etiqueta {
    final hoy = DateUtils.dateOnly(DateTime.now());
    if (grupo.dia == hoy) return 'Hoy';
    if (grupo.dia == hoy.subtract(const Duration(days: 1))) return 'Ayer';
    return DateFormat('EEEE d MMM', 'es_CO').format(grupo.dia);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Container(
      color: tema.colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: Espacio.xl, vertical: Espacio.sm),
      child: Row(children: [
        Expanded(child: Text(_etiqueta, style: tema.textTheme.labelLarge)),
        if (grupo.totalGastoCop > 0)
          Text(formatear(grupo.totalGastoCop, 'COP'),
              style: tema.textTheme.labelLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({super.key, required this.g, required this.cat});
  final Gasto g;
  final Categoria? cat;

  Future<bool> _confirmar(BuildContext context, DismissDirection d) async {
    if (d == DismissDirection.startToEnd) {
      Haptica.confirmar();
      await repo.ignorarGasto(g.id, ignorado: !g.ignorado);
    } else {
      final msg = ScaffoldMessenger.of(context);
      Haptica.alerta();
      await repo.borrarGasto(g.id);
      msg
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          content: const Text('Movimiento borrado'),
          action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.restaurarGasto(g)),
        ));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final dinero = context.dinero;
    final color = switch (g.tipo) {
      'ingreso' => dinero.ingreso,
      'ahorro' => dinero.ahorro,
      _ => tema.colorScheme.onSurface,
    };
    final monto =
        '${g.tipo == 'gasto' ? '' : g.tipo == 'ingreso' ? '+ ' : '→ '}${formatear(g.montoOriginal, g.moneda)}';
    final detalle = [
      cat?.nombre ?? (g.tipo == 'ingreso' ? 'Ingreso' : 'Ahorro'),
      DateFormat.Hm().format(g.fecha),
      if (g.ignorado) 'Ignorado',
    ].join(' · ');

    Widget fondo(Color c, IconData i, String t, Alignment a) => Container(
          color: c,
          alignment: a,
          padding: const EdgeInsets.symmetric(horizontal: Espacio.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, color: tema.colorScheme.onPrimary),
            Text(t, style: tema.textTheme.labelSmall?.copyWith(color: tema.colorScheme.onPrimary)),
          ]),
        );

    return Dismissible(
      key: ValueKey('d${g.id}'),
      confirmDismiss: (d) => _confirmar(context, d),
      background: g.ignorado
          ? fondo(tema.colorScheme.primary, Icons.visibility_outlined, 'Volver a contar', Alignment.centerLeft)
          : fondo(tema.colorScheme.outline, Icons.visibility_off_outlined, 'Ignorar', Alignment.centerLeft),
      secondaryBackground:
          fondo(tema.colorScheme.error, Icons.delete_outline, 'Borrar', Alignment.centerRight),
      child: InkWell(
        onTap: () => abrirCaptura(context, editar: g),
        child: Opacity(
          opacity: g.ignorado ? 0.45 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Espacio.xl, vertical: Espacio.sm),
            child: Row(children: [
              IconoCategoria(cat, tamano: 36),
              const SizedBox(width: Espacio.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(g.descripcion, style: tema.textTheme.bodyLarge),
                  Text(detalle, style: tema.textTheme.bodySmall),
                ]),
              ),
              Text(monto, style: tema.textTheme.monto.copyWith(color: color)),
            ]),
          ),
        ),
      ),
    );
  }
}
