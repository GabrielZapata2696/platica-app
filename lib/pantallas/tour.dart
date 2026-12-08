import 'package:flutter/material.dart';

import '../data/repositorio.dart';
import '../dominio/tour.dart';
import '../ia/extraer_gastos.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import '../util/haptica.dart';

/// Resultado de cerrar el tour: `irACuenta` pide al Shell abrir la pestaña Cuenta.
enum SalidaTour { listo, irACuenta }

/// Abre el tour. Con `marcarVisto` guarda que ya se vio (primer arranque); desde Cuenta no.
Future<SalidaTour?> abrirTour(BuildContext context, {bool marcarVisto = true}) {
  return Navigator.of(context).push<SalidaTour>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => Tour(marcarVisto: marcarVisto)),
  );
}

class _Paso {
  const _Paso(this.titulo, this.texto, this.maqueta);
  final String titulo, texto;
  final Widget Function(BuildContext) maqueta;
}

final _pasos = <_Paso>[
  _Paso('Cuéntame en qué gastas',
      'Platica anota tus gastos y te dice cuánto te queda en el periodo, sin hojas de cálculo.',
      (_) => const _MaquetaResumen()),
  _Paso('Dicta, escribe o fotografía',
      'La barra de abajo es tu atajo. Di «café 8 mil y taxi 15 mil» y Platica separa cada gasto.',
      (_) => const _MaquetaBarra()),
  _Paso('Revisa antes de guardar',
      'Platica propone monto y categoría, tú corriges lo que haga falta. Nada se guarda sin que confirmes.',
      (_) => const _MaquetaRevision()),
  _Paso('Todo queda ordenado',
      'En Movimientos ves cada día con su total. Desliza un gasto para ignorarlo o borrarlo; siempre puedes deshacer.',
      (_) => const _MaquetaMovimientos()),
];

class Tour extends StatefulWidget {
  const Tour({super.key, this.marcarVisto = true});
  final bool marcarVisto;

  @override
  State<Tour> createState() => _TourState();
}

class _TourState extends State<Tour> {
  final _controlador = PageController();
  int _p = 0;
  bool _hayClave = true;

  bool get _ultimo => _p == _pasos.length - 1;

  @override
  void initState() {
    super.initState();
    leerClave().then((c) {
      if (mounted) setState(() => _hayClave = c != null && c.isNotEmpty);
    });
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _cerrar(SalidaTour salida) async {
    if (widget.marcarVisto) await repo.guardarAjuste(claveTourVisto, '1');
    if (!mounted) return;
    Haptica.confirmar();
    Navigator.of(context).pop(salida);
  }

  void _siguiente() => _ultimo
      ? _cerrar(SalidaTour.listo)
      : _controlador.nextPage(
          duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return PopScope(
      // El gesto de atrás cuenta como «saltar»: así no vuelve a salir.
      canPop: !widget.marcarVisto,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) _cerrar(SalidaTour.listo);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(Espacio.sm),
                child: TextButton(
                  onPressed: () => _cerrar(SalidaTour.listo),
                  child: Text(_ultimo ? 'Cerrar' : 'Saltar'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controlador,
                itemCount: _pasos.length,
                onPageChanged: (i) {
                  Haptica.seleccion();
                  setState(() => _p = i);
                },
                itemBuilder: (_, i) => _PaginaPaso(
                  paso: _pasos[i],
                  aviso: i == 1 && !_hayClave
                      ? _AvisoClave(
                          onTap: widget.marcarVisto ? () => _cerrar(SalidaTour.irACuenta) : null)
                      : null,
                ),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _pasos.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.all(Espacio.xs),
                  width: i == _p ? Espacio.xl : Espacio.sm,
                  height: Espacio.sm,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Radios.sm),
                    color: i == _p ? tema.colorScheme.primary : tema.colorScheme.outlineVariant,
                  ),
                ),
            ]),
            Padding(
              padding: Espacio.pagina,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _siguiente,
                  child: Text(_ultimo ? 'Empezar' : 'Siguiente'),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PaginaPaso extends StatelessWidget {
  const _PaginaPaso({required this.paso, this.aviso});
  final _Paso paso;
  final Widget? aviso;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: Espacio.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Maqueta ilustrativa con datos inventados; no es interactiva.
        ExcludeSemantics(
          child: IgnorePointer(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Espacio.lg),
              decoration: BoxDecoration(
                color: tema.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(Radios.lg),
                border: Border.all(color: tema.colorScheme.outlineVariant),
              ),
              child: paso.maqueta(context),
            ),
          ),
        ),
        const SizedBox(height: Espacio.xl),
        Text(paso.titulo, style: tema.textTheme.headlineSmall),
        const SizedBox(height: Espacio.sm),
        Text(paso.texto,
            style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
        if (aviso != null) ...[const SizedBox(height: Espacio.lg), aviso!],
      ]),
    );
  }
}

class _AvisoClave extends StatelessWidget {
  const _AvisoClave({required this.onTap});
  final VoidCallback? onTap; // null: se abrió desde «?», sin atajo a Cuenta

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      color: tema.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(Espacio.md),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Para dictar o escribir libre necesitas pegar tu clave de Gemini en la pestaña Cuenta.',
              style: tema.textTheme.bodyMedium),
          if (onTap != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onTap, child: const Text('Ir a Cuenta')),
            ),
        ]),
      ),
    );
  }
}

// ── Maquetas (datos inventados, sin base de datos) ─────────────────────────

class _MaquetaResumen extends StatelessWidget {
  const _MaquetaResumen();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Hola, Ana', style: tema.textTheme.titleMedium),
      const SizedBox(height: Espacio.md),
      Text('Te quedan', style: tema.textTheme.labelMedium),
      Text(r'$1.240.000', style: tema.textTheme.montoMedio.copyWith(fontSize: 28)),
      const SizedBox(height: Espacio.sm),
      ClipRRect(
        borderRadius: BorderRadius.circular(Radios.sm),
        child: const LinearProgressIndicator(value: 0.38, minHeight: Espacio.sm),
      ),
      const SizedBox(height: Espacio.xs),
      Text(r'Gastaste $760.000 de $2.000.000', style: tema.textTheme.bodySmall),
    ]);
  }
}

class _MaquetaBarra extends StatelessWidget {
  const _MaquetaBarra();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    Widget zona(IconData i, String t) => Padding(
          padding: const EdgeInsets.only(top: Espacio.sm),
          child: Row(children: [
            Icon(i, size: 18, color: tema.colorScheme.primary),
            const SizedBox(width: Espacio.sm),
            Text(t, style: tema.textTheme.bodySmall),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: Espacio.lg, vertical: Espacio.md),
        decoration: BoxDecoration(
          color: tema.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Radios.lg),
        ),
        child: Row(children: [
          Icon(Icons.mic, color: tema.colorScheme.primary),
          const SizedBox(width: Espacio.sm),
          Expanded(child: Text('Dicta un gasto', style: tema.textTheme.bodyLarge)),
          const Icon(Icons.add),
          const SizedBox(width: Espacio.sm),
          const Icon(Icons.more_vert),
        ]),
      ),
      const SizedBox(height: Espacio.sm),
      zona(Icons.mic, 'Voz: «café 8 mil y taxi 15 mil»'),
      zona(Icons.add, 'Manual: un solo movimiento'),
      zona(Icons.more_vert, 'Escribir varios o foto de un recibo'),
    ]);
  }
}

class _FilaMaqueta extends StatelessWidget {
  const _FilaMaqueta(this.icono, this.titulo, this.detalle, this.monto);
  final IconData icono;
  final String titulo, detalle, monto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Espacio.xs),
      child: Row(children: [
        CircleAvatar(
          backgroundColor: tema.colorScheme.primaryContainer,
          child: Icon(icono, color: tema.colorScheme.onPrimaryContainer, size: 20),
        ),
        const SizedBox(width: Espacio.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: tema.textTheme.bodyLarge),
            Text(detalle, style: tema.textTheme.bodySmall),
          ]),
        ),
        Text(monto, style: tema.textTheme.monto),
      ]),
    );
  }
}

class _MaquetaRevision extends StatelessWidget {
  const _MaquetaRevision();

  @override
  Widget build(BuildContext context) => Column(children: [
        const _FilaMaqueta(Icons.restaurant, 'Café', 'Alimentación', r'$8.000'),
        const _FilaMaqueta(Icons.local_taxi, 'Taxi', 'Transporte', r'$15.000'),
        const SizedBox(height: Espacio.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: () {}, child: const Text('Guardar 2 movimientos')),
        ),
      ]);
}

class _MaquetaMovimientos extends StatelessWidget {
  const _MaquetaMovimientos();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Hoy', style: tema.textTheme.titleSmall)),
        Text(r'-$23.000', style: tema.textTheme.monto),
      ]),
      const _FilaMaqueta(Icons.restaurant, 'Café', 'Alimentación', r'$8.000'),
      const _FilaMaqueta(Icons.local_taxi, 'Taxi', 'Transporte', r'$15.000'),
      const SizedBox(height: Espacio.sm),
      Row(children: [
        Icon(Icons.swipe_left, size: 18, color: tema.colorScheme.error),
        const SizedBox(width: Espacio.sm),
        Text('Desliza para borrar · Deshacer', style: tema.textTheme.bodySmall),
      ]),
    ]);
  }
}
