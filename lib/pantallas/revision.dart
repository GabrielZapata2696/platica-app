import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../data/tasa.dart';
import '../dominio/fechas.dart';
import '../dominio/moneda.dart';
import '../ia/extraer_gastos.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import '../util/haptica.dart';
import '../widgets/campo_monto.dart';
import '../widgets/hoja.dart';
import '../widgets/icono_categoria.dart';
import '../widgets/selector_categoria.dart';

/// Revisión de lo que entendió la IA: nada se guarda hasta confirmar aquí.
Future<void> abrirRevision(
    BuildContext context, List<MovimientoPropuesto> items, List<Categoria> categorias) {
  // El messenger se toma antes de abrir: la hoja se cierra antes del SnackBar.
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      builder: (_, scroll) => _Revision(
          items: items, categorias: categorias, scroll: scroll, messenger: messenger),
    ),
  );
}

class _Revision extends StatefulWidget {
  const _Revision({
    required this.items,
    required this.categorias,
    required this.scroll,
    required this.messenger,
  });
  final List<MovimientoPropuesto> items;
  final List<Categoria> categorias;
  final ScrollController scroll;
  final ScaffoldMessengerState messenger;

  @override
  State<_Revision> createState() => _RevisionState();
}

class _RevisionState extends State<_Revision> {
  late final List<MovimientoPropuesto> _items = List.of(widget.items);

  /// Se incrementa cuando una fila cambia un dato: solo el pie la escucha.
  final _cambios = ValueNotifier<int>(0);
  final _tasa = ValueNotifier<double?>(null);

  bool get _hayUsd => _items.any((m) => m.moneda == 'USD');

  bool get _valido =>
      _items.isNotEmpty &&
      _items.every((m) =>
          (m.monto ?? 0) > 0 &&
          !m.porConfirmar &&
          (m.tipo != 'gasto' || m.categoriaId != null)) &&
      (!_hayUsd || (_tasa.value ?? 0) > 0);

  @override
  void initState() {
    super.initState();
    if (_hayUsd) {
      tasaUsdCop().then((t) {
        if (mounted) _tasa.value = t;
      });
    }
  }

  @override
  void dispose() {
    _cambios.dispose();
    _tasa.dispose();
    super.dispose();
  }

  bool _guardando = false;

  Future<void> _guardar() async {
    if (_guardando) return;
    _guardando = true;
    try {
      await _guardarTodo();
    } catch (_) {
      _guardando = false;
      widget.messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('No pude guardar. Intenta de nuevo.')));
    }
  }

  Future<void> _guardarTodo() async {
    final tasa = _tasa.value;
    final n = _items.length;
    await repo.guardarGastos([
      for (final m in _items)
        GastosCompanion.insert(
          tipo: m.tipo,
          descripcion: m.descripcion.isEmpty
              ? (widget.categorias.where((c) => c.id == m.categoriaId).firstOrNull?.nombre ??
                  (m.tipo == 'ingreso' ? 'Ingreso' : 'Ahorro'))
              : m.descripcion,
          montoOriginal: m.monto!,
          moneda: Value(m.moneda),
          tasaACop: Value(m.moneda == 'USD' ? tasa! : 1.0),
          montoCop: m.moneda == 'USD' ? aCop(m.monto!, tasa!) : m.monto!,
          categoriaId: Value(m.categoriaId),
          fecha: m.fecha,
        ),
    ]);
    Haptica.confirmar();
    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(n == 1 ? 'Movimiento guardado' : '$n movimientos guardados')));
    if (mounted) Navigator.pop(context);
  }

  void _quitar(MovimientoPropuesto m) {
    Haptica.alerta();
    setState(() => _items.remove(m));
    _cambios.value++;
    if (_items.isEmpty) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return HojaBase(
      scroll: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Esto entendí', style: tema.textTheme.titleLarge),
          Text('Revisa y corrige antes de guardar.', style: tema.textTheme.bodySmall),
          const SizedBox(height: Espacio.sm),
          Expanded(
            child: ListView(
              controller: widget.scroll,
              children: [
                for (final m in _items)
                  _FilaPropuesta(
                    key: ObjectKey(m),
                    m: m,
                    categorias: widget.categorias,
                    onCambio: () => _cambios.value++,
                    onBorrar: () => _quitar(m),
                  ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([_cambios, _tasa]),
            builder: (_, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_hayUsd && (_tasa.value ?? 0) <= 0)
                  Padding(
                    padding: const EdgeInsets.only(top: Espacio.sm),
                    child: Text('Falta la tasa USD → COP. Conéctate a internet para cargarla.',
                        style: tema.textTheme.bodyMedium
                            ?.copyWith(color: tema.colorScheme.error)),
                  ),
                const SizedBox(height: Espacio.md),
                FilledButton(
                  onPressed: _valido ? _guardar : null,
                  child: Text(_items.length == 1 ? 'Guardar' : 'Guardar ${_items.length}'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaPropuesta extends StatefulWidget {
  const _FilaPropuesta({
    super.key,
    required this.m,
    required this.categorias,
    required this.onCambio,
    required this.onBorrar,
  });
  final MovimientoPropuesto m;
  final List<Categoria> categorias;
  final VoidCallback onCambio;
  final VoidCallback onBorrar;

  @override
  State<_FilaPropuesta> createState() => _FilaPropuestaState();
}

class _FilaPropuestaState extends State<_FilaPropuesta> {
  MovimientoPropuesto get m => widget.m;

  late final _desc = TextEditingController(text: m.descripcion);
  late final _monto =
      TextEditingController(text: m.monto == null ? '' : montoATexto(m.monto!, m.moneda));
  late bool _abierta =
      m.porConfirmar || (m.monto ?? 0) <= 0 || (m.tipo == 'gasto' && m.categoriaId == null);

  bool get _usd => m.moneda == 'USD';

  @override
  void dispose() {
    _desc.dispose();
    _monto.dispose();
    super.dispose();
  }

  void _cambio(VoidCallback f) {
    setState(f);
    widget.onCambio();
  }

  Future<void> _elegirFecha() async {
    final f = await elegirFechaHora(context, m.fecha);
    if (f != null) _cambio(() => m.fecha = f);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final etiquetaTipo =
        switch (m.tipo) { 'ingreso' => 'Ingreso', 'ahorro' => 'Ahorro', _ => null };
    return Card(
      elevation: 0,
      color: m.porConfirmar ? tema.colorScheme.errorContainer : tema.colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.symmetric(vertical: Espacio.xs + 2),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(Espacio.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.deFoto)
              Padding(
                padding: const EdgeInsets.only(bottom: Espacio.xs),
                child: Row(children: [
                  Icon(Icons.document_scanner, size: 14, color: tema.colorScheme.primary),
                  const SizedBox(width: Espacio.xs),
                  Text('leído de la foto',
                      style: tema.textTheme.labelSmall?.copyWith(color: tema.colorScheme.primary)),
                ]),
              ),
            _abierta ? _editor(tema, etiquetaTipo) : _resumen(tema, etiquetaTipo),
          ],
        ),
      ),
    );
  }

  Widget _resumen(ThemeData tema, String? etiquetaTipo) {
    final cat = widget.categorias.where((c) => c.id == m.categoriaId).firstOrNull;
    final titulo = m.descripcion.isEmpty ? (cat?.nombre ?? etiquetaTipo ?? 'Sin descripción') : m.descripcion;
    return InkWell(
      onTap: () => setState(() => _abierta = true),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: tema.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Espacio.xs),
            Wrap(spacing: Espacio.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (m.tipo == 'gasto')
                Chip(
                  avatar: IconoCategoria(cat, tamano: 18),
                  label: Text(cat?.nombre ?? 'Sin categoría'),
                  visualDensity: VisualDensity.compact,
                  labelStyle: tema.textTheme.labelSmall,
                )
              else
                Text(etiquetaTipo!, style: tema.textTheme.labelMedium),
              Text(etiquetaFecha(m.fecha), style: tema.textTheme.bodySmall),
            ]),
          ]),
        ),
        const SizedBox(width: Espacio.sm),
        Text((m.monto ?? 0) > 0 ? formatear(m.monto!, m.moneda) : 'Sin monto',
            style: tema.textTheme.monto),
      ]),
    );
  }

  Widget _editor(ThemeData tema, String? etiquetaTipo) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: TextField(
            controller: _desc,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Descripción',
              prefixText: etiquetaTipo == null ? null : '$etiquetaTipo · ',
            ),
            onChanged: (v) => m.descripcion = v.trim(),
          ),
        ),
        IconButton(onPressed: widget.onBorrar, icon: const Icon(Icons.close), tooltip: 'Quitar'),
      ]),
      CampoMonto(
        controller: _monto,
        moneda: m.moneda,
        textInputAction: TextInputAction.done,
        helperText: (m.monto ?? 0) > 0 ? formatear(m.monto!, m.moneda) : 'Falta el monto',
        onChanged: (v) => _cambio(() {
          m.monto = _usd ? parsearCentavos(v) : int.tryParse(v);
          m.porConfirmar = false; // si lo tocó, ya lo revisó
        }),
      ),
      if (m.tipo == 'gasto') ...[
        const SizedBox(height: Espacio.sm),
        SelectorCategoria(
          categorias: widget.categorias,
          seleccionada: m.categoriaId,
          onCambio: (id) => _cambio(() => m.categoriaId = id),
        ),
      ],
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: _elegirFecha,
          icon: const Icon(Icons.calendar_today, size: 16),
          label: Text(etiquetaFecha(m.fecha)),
        ),
      ),
      if (m.porConfirmar)
        Row(children: [
          Expanded(
            child: Text(
              '¿Seguro que son ${formatear(m.monto ?? 0, 'COP')}? Si querías decir miles, corrígelo.',
              style: tema.textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: () => _cambio(() => m.porConfirmar = false),
            child: const Text('Está bien'),
          ),
        ]),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: () => setState(() => _abierta = false),
          child: const Text('Listo'),
        ),
      ),
    ]);
  }
}
