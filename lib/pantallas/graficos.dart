import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../dominio/agrupacion.dart';
import '../dominio/iconos.dart';
import '../dominio/moneda.dart';
import '../dominio/periodo.dart';
import '../dominio/resumen.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import '../widgets/estados.dart';

Future<void> abrirGraficos(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _Graficos()));

class _Graficos extends StatefulWidget {
  const _Graficos();

  @override
  State<_Graficos> createState() => _GraficosState();
}

class _GraficosState extends State<_Graficos> {
  Periodo _periodo = Periodo.de(DateTime.now());
  late Stream<List<Gasto>> _gastos = _abrir();
  final _cats = repo.watchCategorias();

  Stream<List<Gasto>> _abrir() => repo.watchGastos(desde: _periodo.inicio, hasta: _periodo.fin);

  void _ir(Periodo p) => setState(() {
        _periodo = p;
        _gastos = _abrir();
      });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final mes = DateFormat.yMMMM('es_CO').format(_periodo.inicio);
    return Scaffold(
      appBar: AppBar(title: const Text('Gráficos')),
      body: ListView(padding: Espacio.pagina, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
              tooltip: 'Mes anterior',
              onPressed: () => _ir(_periodo.anterior),
              icon: const Icon(Icons.chevron_left)),
          Text(mes, style: tema.textTheme.titleMedium),
          IconButton(
              tooltip: 'Mes siguiente',
              onPressed: () => _ir(_periodo.siguiente),
              icon: const Icon(Icons.chevron_right)),
        ]),
        const SizedBox(height: Espacio.md),
        StreamBuilder<List<Gasto>>(
          stream: _gastos,
          builder: (_, g) => StreamBuilder<List<Categoria>>(
            stream: _cats,
            builder: (_, c) {
              if (g.hasError || c.hasError) {
                return const EstadoError(mensaje: 'No pude cargar los gráficos.');
              }
              if (!g.hasData || !c.hasData) return const Esqueleto(alto: 240);
              final r = resumir(g.data!);
              if (r.gastado == 0) {
                return const EstadoVacio(
                    icono: Icons.pie_chart_outline,
                    titulo: 'Sin gastos en este mes',
                    detalle: 'Cuando registres gastos verás aquí a dónde se va tu plata.');
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Por categoría', style: tema.textTheme.titleMedium),
                const SizedBox(height: Espacio.md),
                _Dona(resumen: r, categorias: c.data!),
                const SizedBox(height: Espacio.xl),
                Text('Por día', style: tema.textTheme.titleMedium),
                const SizedBox(height: Espacio.md),
                _Barras(dias: gastoPorDia(g.data!, _periodo.inicio, _periodo.fin)),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

class _Dona extends StatelessWidget {
  const _Dona({required this.resumen, required this.categorias});
  final Resumen resumen;
  final List<Categoria> categorias;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final brillo = Theme.brightnessOf(context);
    final filas = resumen.porCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    Categoria? cat(int? id) => categorias.where((c) => c.id == id).firstOrNull;
    Color color(int? id) => colorCategoria(cat(id)?.color ?? 0xFF7A7A7A, brillo);
    return Column(children: [
      SizedBox(
        height: 200,
        child: PieChart(PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: 56,
          sections: [
            for (final e in filas)
              PieChartSectionData(
                value: e.value.toDouble(),
                color: color(e.key),
                radius: 36,
                showTitle: false,
              ),
          ],
        )),
      ),
      const SizedBox(height: Espacio.md),
      for (final e in filas)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Espacio.xs),
          child: Row(children: [
            Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color(e.key))),
            const SizedBox(width: Espacio.sm),
            Expanded(child: Text(cat(e.key)?.nombre ?? 'Sin categoría')),
            Text('${(e.value * 100 / resumen.gastado).round()}%', style: tema.textTheme.bodySmall),
            const SizedBox(width: Espacio.md),
            Text(formatear(e.value, 'COP'), style: tema.textTheme.monto),
          ]),
        ),
    ]);
  }
}

class _Barras extends StatelessWidget {
  const _Barras({required this.dias});
  final List<int> dias;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return SizedBox(
      height: 180,
      child: BarChart(BarChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 22,
              getTitlesWidget: (v, _) {
                final d = v.toInt() + 1;
                return d == 1 || d % 5 == 0
                    ? Padding(
                        padding: const EdgeInsets.only(top: Espacio.xs),
                        child: Text('$d', style: tema.textTheme.labelSmall))
                    : const SizedBox.shrink();
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (grupo, _, barra, _) => BarTooltipItem(
              'Día ${grupo.x + 1}\n${formatear(barra.toY.round(), 'COP')}',
              tema.textTheme.labelMedium!.copyWith(color: tema.colorScheme.onInverseSurface),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < dias.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: dias[i].toDouble(),
                width: 5,
                color: tema.colorScheme.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ]),
        ],
      )),
    );
  }
}
