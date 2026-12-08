import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../dominio/moneda.dart';
import '../dominio/periodo.dart';
import '../dominio/presupuesto.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import '../widgets/estados.dart';
import '../widgets/icono_categoria.dart';
import '../widgets/textos.dart';
import 'entrada_ia.dart';
import 'inicio_modelo.dart';
import 'metas.dart';
import 'tour.dart';

/// Pantalla de Inicio: lo que gastas y lo que te queda en el periodo (RF-05).
class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  final _m = InicioModelo();

  @override
  void dispose() {
    _m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _m,
      builder: (context, _) {
        final r = _m.resumen;
        final Widget cuerpo;
        if (_m.error) {
          return EstadoError(onReintentar: _m.reintentar);
        } else if (_m.cargando) {
          cuerpo = const _EsqueletoInicio();
        } else {
          cuerpo = Column(
            key: ValueKey(_m.periodo),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: TarjetaMetrica(
                    titulo: 'Te quedan',
                    valor: formatear(r.quedan, 'COP'),
                    color: r.quedan < 0 ? context.dinero.excedido : null,
                    detalle: 'de ${formatear(r.ingresos, 'COP')} de ingresos',
                  ),
                ),
                const SizedBox(width: Espacio.md),
                Expanded(
                  child: TarjetaMetrica(
                    titulo: 'Tus metas',
                    valor: formatear(r.ahorrado, 'COP'),
                    detalle: _m.metas.isEmpty
                        ? 'Toca para crear una'
                        : '${_m.metas.length == 1 ? '1 meta' : '${_m.metas.length} metas'} · de ${formatear(_m.aporteMetas, 'COP')} al mes',
                    onTap: () => abrirMetas(context),
                  ),
                ),
              ]),
              const SizedBox(height: Espacio.xl),
              const EtiquetaSeccion('Gastos por categoría'),
              const SizedBox(height: Espacio.sm),
              if (r.numGastos == 0)
                EstadoVacio(
                  icono: Icons.receipt_long_outlined,
                  titulo: 'Sin gastos en este periodo',
                  detalle: 'Cuéntame en qué gastaste y lo anoto.',
                  accion: FilledButton.tonalIcon(
                    onPressed: () => abrirDictado(context),
                    icon: const Icon(Icons.mic),
                    label: const Text('Dictar un gasto'),
                  ),
                ),
              for (final f in _m.filas) _FilaCategoria(cat: f.cat, monto: f.gastado),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(Espacio.lg, Espacio.lg, Espacio.lg, Espacio.lg),
          children: [
            const _Saludo(),
            const SizedBox(height: Espacio.md),
            _ResumenPeriodo(m: _m),
            const SizedBox(height: Espacio.lg),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              // El entrante llega desde el lado de la dirección; el saliente se va al contrario.
              transitionBuilder: (child, a) {
                final entra = child.key == ValueKey(_m.periodo);
                final lado = (entra ? 0.15 : -0.15) * _m.direccion;
                return SlideTransition(
                  position: Tween(begin: Offset(lado, 0), end: Offset.zero).animate(a),
                  child: FadeTransition(opacity: a, child: child),
                );
              },
              child: cuerpo,
            ),
          ],
        );
      },
    );
  }
}

class _Saludo extends StatelessWidget {
  const _Saludo();

  @override
  Widget build(BuildContext context) => Row(children: [
        IconButton(
          tooltip: 'Menú',
          icon: const Icon(Icons.menu),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        Expanded(
          child: StreamBuilder<String?>(
            stream: repo.watchAjuste('nombre'),
            builder: (_, n) => Text(
              n.data == null || n.data!.isEmpty ? 'Hola' : 'Hola, ${n.data}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Cómo funciona',
          icon: const Icon(Icons.help_outline),
          onPressed: () => abrirTour(context, marcarVisto: false),
        ),
      ]);
}

class _EsqueletoInicio extends StatelessWidget {
  const _EsqueletoInicio();

  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Esqueleto(alto: 88, radio: Radios.md)),
            SizedBox(width: Espacio.md),
            Expanded(child: Esqueleto(alto: 88, radio: Radios.md)),
          ]),
          SizedBox(height: Espacio.xl),
          Esqueleto(ancho: 140),
          SizedBox(height: Espacio.md),
          Esqueleto(alto: 36),
          SizedBox(height: Espacio.md),
          Esqueleto(alto: 36),
          SizedBox(height: Espacio.md),
          Esqueleto(alto: 36),
        ],
      );
}

/// Mes entre chevrones (toque = periodo actual), monto grande y variación vs mes anterior.
class _ResumenPeriodo extends StatelessWidget {
  const _ResumenPeriodo({required this.m});
  final InicioModelo m;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final p = m.periodo;
    final pct = m.pct;
    final mes = toBeginningOfSentenceCase(DateFormat('MMMM y', 'es_CO').format(p.inicio));
    return Column(children: [
      Row(children: [
        IconButton(
          onPressed: () => m.irA(p.anterior),
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Mes anterior',
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(Radios.sm),
            onTap: () => m.irA(Periodo.de(DateTime.now())),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Espacio.sm),
              child: Text(mes, textAlign: TextAlign.center, style: tema.textTheme.titleMedium),
            ),
          ),
        ),
        IconButton(
          onPressed: m.hayPosterior ? () => m.irA(p.siguiente) : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Mes siguiente',
        ),
      ]),
      Text('Gastaste', style: tema.textTheme.bodyMedium),
      TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: m.resumen.gastado),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => Text(formatear(v, 'COP'), style: tema.textTheme.montoGrande),
      ),
      const SizedBox(height: Espacio.xs),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Espacio.sm,
        children: [
          Text('${m.resumen.numGastos} ${m.resumen.numGastos == 1 ? 'gasto' : 'gastos'}',
              style: tema.textTheme.bodySmall),
          if (pct != null) _PastillaCambio(pct: pct, mesPrevio: p.anterior.inicio),
        ],
      ),
    ]);
  }
}

class _PastillaCambio extends StatelessWidget {
  const _PastillaCambio({required this.pct, required this.mesPrevio});
  final int pct;
  final DateTime mesPrevio;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    // Gastar más no es un error: sube en tono neutro; bajar sí se celebra.
    final color = pct <= 0 ? context.dinero.ok : tema.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Espacio.sm, vertical: Espacio.xs),
      decoration: BoxDecoration(
        color: tema.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(Radios.lg),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(pct > 0 ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: color),
        const SizedBox(width: Espacio.xs),
        Text('${pct.abs()}% vs ${DateFormat.MMMM('es_CO').format(mesPrevio)}',
            style: tema.textTheme.labelMedium?.copyWith(color: color)),
      ]),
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
    final color = estado == null
        ? null
        : estado.excedido
            ? context.dinero.excedido
            : estado.cerca
                ? context.dinero.cerca
                : context.dinero.ok;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Espacio.sm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconoCategoria(cat, tamano: 36),
        const SizedBox(width: Espacio.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(cat?.nombre ?? 'Sin categoría', style: tema.textTheme.bodyLarge)),
              Text(formatear(monto, 'COP'), style: tema.textTheme.monto),
            ]),
            if (estado != null) ...[
              const SizedBox(height: Espacio.sm),
              LinearProgressIndicator(
                value: estado.progreso,
                minHeight: 6,
                borderRadius: BorderRadius.circular(Radios.sm),
                color: color,
                backgroundColor: tema.colorScheme.surfaceContainerHighest,
              ),
              const SizedBox(height: Espacio.xs),
              Text(
                estado.excedido
                    ? '${formatear(estado.exceso, 'COP')} de más'
                    : '${(estado.progreso * 100).round()}% · quedan ${formatear(estado.restante, 'COP')}',
                style: tema.textTheme.bodySmall?.copyWith(color: estado.excedido ? color : null),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}
