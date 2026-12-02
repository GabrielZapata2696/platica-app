import 'package:drift/drift.dart' show BooleanExpressionOperators, ComparableExpr;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../dominio/iconos.dart';
import '../dominio/moneda.dart';
import '../dominio/periodo.dart';
import '../dominio/presupuesto.dart';
import '../dominio/resumen.dart';
import 'metas.dart';

/// Pantalla de Inicio: lo que gastas y lo que te queda en el periodo (RF-05).
class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  Periodo _p = Periodo.de(DateTime.now());

  // Un solo stream cubre el periodo actual y el anterior (para el % de cambio).
  late final _nombre = db.leerAjuste('nombre');

  Stream<List<Gasto>> get _movimientos => (db.select(db.gastos)
        ..where((g) =>
            g.fecha.isBiggerOrEqualValue(_p.anterior.inicio) &
            g.fecha.isSmallerThanValue(_p.fin)))
      .watch();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final hayPosterior = !_p.siguiente.inicio.isAfter(DateTime.now());
    final mes = DateFormat('MMMM y', 'es_CO');
    return StreamBuilder<List<Categoria>>(
      stream: db.select(db.categorias).watch(),
      builder: (context, cs) {
        final cats = {for (final c in cs.data ?? const <Categoria>[]) c.id: c};
        return StreamBuilder<List<Meta>>(
          stream: db.select(db.metas).watch(),
          builder: (context, ms) {
            final metas = ms.data ?? const <Meta>[];
            final numMetas = metas.length;
            final aporteTotal = metas.fold(0, (s, m) => s + m.aporteMensual);
            return StreamBuilder<List<Gasto>>(
              stream: _movimientos,
              builder: (context, gs) {
                final todos = gs.data ?? const <Gasto>[];
                final actual = resumir(todos.where((g) => _p.contiene(g.fecha)));
                final previo = resumir(todos.where((g) => _p.anterior.contiene(g.fecha)));
                final pct = variacionPct(actual.gastado, previo.gastado);
                // Categorías con gasto en el periodo, más las que tienen tope aunque no hayan gastado.
                final filasCat = <({Categoria? cat, int gastado})>[
                  for (final c in cats.values)
                    if (actual.porCategoria[c.id] != null || (c.topeMensual != null && !c.oculta))
                      (cat: c, gastado: actual.porCategoria[c.id] ?? 0),
                  if (actual.porCategoria[null] != null)
                    (cat: null, gastado: actual.porCategoria[null]!),
                ]..sort((a, b) => b.gastado.compareTo(a.gastado));
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    FutureBuilder<String?>(
                      future: _nombre,
                      builder: (_, n) => Text(
                        n.data == null || n.data!.isEmpty ? 'Hola' : 'Hola, ${n.data}',
                        style: tema.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(mes.format(_p.inicio).toUpperCase(), style: tema.textTheme.labelMedium),
                        Row(children: [
                          IconButton(
                            onPressed: () => setState(() => _p = _p.anterior),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          IconButton(
                            onPressed: hayPosterior ? () => setState(() => _p = _p.siguiente) : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ]),
                      ],
                    ),
                    Text('Gastaste', style: tema.textTheme.bodyMedium),
                    Text(formatear(actual.gastado, 'COP'),
                        style: tema.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Text('Pesos · ${actual.numGastos} ${actual.numGastos == 1 ? 'gasto' : 'gastos'}',
                          style: tema.textTheme.bodySmall),
                      if (pct != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${pct > 0 ? '+' : ''}$pct% vs ${DateFormat.MMMM('es_CO').format(_p.anterior.inicio)}',
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: pct <= 0 ? Colors.green.shade700 : tema.colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ]),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(
                        child: _Tarjeta(
                          titulo: 'Te quedan',
                          valor: formatear(actual.quedan, 'COP'),
                          color: actual.quedan < 0 ? tema.colorScheme.error : null,
                          detalle: 'de ${formatear(actual.ingresos, 'COP')} de ingresos',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Tarjeta(
                          titulo: 'Tus metas',
                          valor: formatear(actual.ahorrado, 'COP'),
                          detalle: numMetas == 0
                              ? 'Toca para crear una'
                              : '${numMetas == 1 ? '1 meta' : '$numMetas metas'} · de ${formatear(aporteTotal, 'COP')} al mes',
                          onTap: () => abrirMetas(context),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 24),
                    Text('GASTOS POR CATEGORÍA', style: tema.textTheme.labelSmall),
                    const SizedBox(height: 8),
                    if (filasCat.isEmpty)
                      Text('Sin gastos en este periodo.', style: tema.textTheme.bodyMedium),
                    for (final f in filasCat) _FilaCategoria(cat: f.cat, monto: f.gastado),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    required this.titulo,
    required this.valor,
    required this.detalle,
    this.color,
    this.onTap,
  });
  final String titulo, valor, detalle;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: tema.colorScheme.surfaceContainerLow,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: tema.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(valor,
                  style: tema.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
              Text(detalle, style: tema.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaCategoria extends StatelessWidget {
  const _FilaCategoria({required this.cat, required this.monto});
  final Categoria? cat;
  final int monto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tope = cat?.topeMensual;
    final estado = tope == null ? null : EstadoTope(monto, tope);
    final rojo = tema.colorScheme.error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(iconos[cat?.icono] ?? Icons.more_horiz, size: 20, color: Color(cat?.color ?? 0xFF7A7A7A)),
          const SizedBox(width: 12),
          Expanded(child: Text(cat?.nombre ?? 'Sin categoría', style: tema.textTheme.bodyLarge)),
          Text(formatear(monto, 'COP'),
              style: tema.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        ]),
        if (estado != null) ...[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: estado.progreso,
              minHeight: 6,
              color: estado.excedido ? rojo : Colors.green.shade600,
              backgroundColor: tema.colorScheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 2),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('tope de ${formatear(estado.tope, 'COP')}', style: tema.textTheme.bodySmall),
            Text(
              estado.excedido
                  ? '${formatear(estado.exceso, 'COP')} de más'
                  : 'quedan ${formatear(estado.restante, 'COP')}',
              style: tema.textTheme.bodySmall?.copyWith(
                color: estado.excedido ? rojo : null,
                fontWeight: estado.excedido ? FontWeight.w600 : null,
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}
