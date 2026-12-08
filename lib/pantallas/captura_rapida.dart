import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../data/tasa.dart';
import '../dominio/fechas.dart';
import '../dominio/moneda.dart';
import '../tema/espacio.dart';
import '../util/haptica.dart';
import '../widgets/campo_monto.dart';
import '../widgets/hoja.dart';
import '../widgets/selector_categoria.dart';

/// Hoja inferior para crear o editar un movimiento (RF-02).
Future<void> abrirCaptura(BuildContext context, {Gasto? editar}) {
  // El messenger se toma aquí: la hoja se cierra antes de mostrar el SnackBar.
  final messenger = ScaffoldMessenger.of(context);
  return mostrarHoja<void>(context, (_) => _Captura(editar: editar, messenger: messenger));
}

class _Captura extends StatefulWidget {
  const _Captura({required this.messenger, this.editar});
  final Gasto? editar;
  final ScaffoldMessengerState messenger;

  @override
  State<_Captura> createState() => _CapturaState();
}

class _CapturaState extends State<_Captura> {
  late String _tipo = widget.editar?.tipo ?? 'gasto';
  late String _moneda = widget.editar?.moneda ?? 'COP';
  late final _monto = TextEditingController(
      text: widget.editar == null
          ? ''
          : montoATexto(widget.editar!.montoOriginal, widget.editar!.moneda));
  late final _desc = TextEditingController(text: widget.editar?.descripcion ?? '');
  late final _tasa = TextEditingController(
      text: widget.editar?.moneda == 'USD' ? '${widget.editar!.tasaACop}' : '');
  late int? _categoriaId = widget.editar?.categoriaId;
  late DateTime _fecha = widget.editar?.fecha ?? DateTime.now();
  late final Future<List<Categoria>> _categorias = repo.categoriasVisibles();

  /// Monto en la moneda elegida: pesos (COP) o centavos (USD).
  int get _valor =>
      _moneda == 'USD' ? (parsearCentavos(_monto.text) ?? 0) : (int.tryParse(_monto.text) ?? 0);
  double? get _tasaNum => double.tryParse(_tasa.text.replaceAll(',', '.'));
  int get _montoCop => _moneda == 'USD' ? aCop(_valor, _tasaNum ?? 0) : _valor;
  bool get _valido =>
      _valor > 0 &&
      (_moneda == 'COP' || (_tasaNum ?? 0) > 0) &&
      (_tipo != 'gasto' || _categoriaId != null);

  @override
  void initState() {
    super.initState();
    if (_moneda == 'USD' && _tasa.text.isEmpty) _pedirTasa();
  }

  @override
  void dispose() {
    _monto.dispose();
    _desc.dispose();
    _tasa.dispose();
    super.dispose();
  }

  Future<void> _pedirTasa() async {
    final t = await tasaUsdCop();
    if (!mounted || t == null || _tasa.text.isNotEmpty) return;
    _tasa.text = t.toStringAsFixed(2);
  }

  void _cambiarTipo(String t) {
    Haptica.seleccion();
    setState(() => _tipo = t);
  }

  void _cambiarMoneda(String m) {
    Haptica.seleccion();
    setState(() {
      _moneda = m;
      _monto.clear(); // evita leer dólares como pesos o al revés
    });
    if (m == 'USD' && _tasa.text.isEmpty) _pedirTasa();
  }

  Future<void> _elegirFecha() async {
    final f = await elegirFechaHora(context, _fecha);
    if (f != null) setState(() => _fecha = f);
  }

  bool _guardando = false;

  Future<void> _guardar() async {
    if (!_valido || _guardando) return;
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
    final cats = await _categorias;
    final nombreCat = cats.where((c) => c.id == _categoriaId).firstOrNull?.nombre;
    final desc = _desc.text.trim().isEmpty
        ? (nombreCat ?? (_tipo == 'ingreso' ? 'Ingreso' : 'Ahorro'))
        : _desc.text.trim();
    final cat = _tipo == 'gasto' ? _categoriaId : null;
    final tasa = _moneda == 'USD' ? _tasaNum! : 1.0;
    final e = widget.editar;
    int? idNuevo;
    if (e == null) {
      idNuevo = await repo.guardarGasto(GastosCompanion.insert(
        tipo: _tipo,
        descripcion: desc,
        montoOriginal: _valor,
        moneda: Value(_moneda),
        tasaACop: Value(tasa),
        montoCop: _montoCop,
        categoriaId: Value(cat),
        fecha: _fecha,
      ));
    } else {
      await repo.actualizarGasto(e.copyWith(
        tipo: _tipo,
        descripcion: desc,
        montoOriginal: _valor,
        moneda: _moneda,
        tasaACop: tasa,
        montoCop: _montoCop,
        categoriaId: Value(cat),
        fecha: _fecha,
      ));
    }
    Haptica.confirmar();
    if (idNuevo != null) {
      final id = idNuevo;
      widget.messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: const Text('Movimiento guardado'),
          action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.borrarGasto(id)),
        ));
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _ignorar() async {
    final e = widget.editar!;
    await repo.ignorarGasto(e.id, ignorado: !e.ignorado);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _borrar() async {
    final e = widget.editar!;
    await repo.borrarGasto(e.id);
    Haptica.alerta();
    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Movimiento borrado'),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.restaurarGasto(e)),
      ));
    if (mounted) Navigator.pop(context);
  }

  String _ayudaTasa() => _valor > 0 && (_tasaNum ?? 0) > 0
      ? '= ${formatear(_montoCop, 'COP')}'
      : 'Escríbela si no cargó sola';

  @override
  Widget build(BuildContext context) {
    final e = widget.editar;
    final usd = _moneda == 'USD';
    return HojaBase(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SelectorTipo(tipo: _tipo, onCambio: _cambiarTipo),
          const SizedBox(height: Espacio.lg),
          _FilaMonto(
            moneda: _moneda,
            controller: _monto,
            autofocus: e == null,
            onMoneda: _cambiarMoneda,
          ),
          if (usd) ...[
            const SizedBox(height: Espacio.sm),
            _CampoTasa(controller: _tasa, monto: _monto, ayuda: _ayudaTasa),
          ],
          const SizedBox(height: Espacio.sm),
          TextField(
            controller: _desc,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(hintText: 'Descripción (opcional)'),
            onSubmitted: (_) => _guardar(),
          ),
          if (_tipo == 'gasto') ...[
            const SizedBox(height: Espacio.md),
            FutureBuilder<List<Categoria>>(
              future: _categorias,
              builder: (_, snap) => SelectorCategoria(
                categorias: snap.data ?? const [],
                seleccionada: _categoriaId,
                onCambio: (id) => setState(() => _categoriaId = id),
              ),
            ),
          ],
          const SizedBox(height: Espacio.sm),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _elegirFecha,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(etiquetaFecha(_fecha)),
            ),
          ),
          // Solo el botón escucha monto y tasa; el resto de la hoja no se reconstruye.
          ListenableBuilder(
            listenable: Listenable.merge([_monto, _tasa]),
            builder: (_, _) => FilledButton(
              onPressed: _valido ? _guardar : null,
              child: const Text('Guardar'),
            ),
          ),
          if (e != null)
            _AccionesEdicion(ignorado: e.ignorado, onIgnorar: _ignorar, onBorrar: _borrar),
        ],
      ),
    );
  }
}

class _SelectorTipo extends StatelessWidget {
  const _SelectorTipo({required this.tipo, required this.onCambio});
  final String tipo;
  final ValueChanged<String> onCambio;

  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'gasto', label: Text('Gasto')),
          ButtonSegment(value: 'ingreso', label: Text('Ingreso')),
          ButtonSegment(value: 'ahorro', label: Text('Ahorro')),
        ],
        selected: {tipo},
        onSelectionChanged: (s) => onCambio(s.first),
      );
}

class _FilaMonto extends StatelessWidget {
  const _FilaMonto({
    required this.moneda,
    required this.controller,
    required this.autofocus,
    required this.onMoneda,
  });
  final String moneda;
  final TextEditingController controller;
  final bool autofocus;
  final ValueChanged<String> onMoneda;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          DropdownButton<String>(
            value: moneda,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'COP', child: Text('COP')),
              DropdownMenuItem(value: 'USD', child: Text('USD')),
            ],
            onChanged: (m) => onMoneda(m!),
          ),
          const SizedBox(width: Espacio.sm),
          Expanded(
            child: CampoMonto(
              controller: controller,
              moneda: moneda,
              autofocus: autofocus,
              textInputAction: TextInputAction.next,
              estilo: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ],
      );
}

class _CampoTasa extends StatelessWidget {
  const _CampoTasa({required this.controller, required this.monto, required this.ayuda});
  final TextEditingController controller, monto;
  final String Function() ayuda;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([controller, monto]),
        builder: (_, _) => TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(labelText: 'Tasa USD → COP', helperText: ayuda()),
        ),
      );
}

class _AccionesEdicion extends StatelessWidget {
  const _AccionesEdicion(
      {required this.ignorado, required this.onIgnorar, required this.onBorrar});
  final bool ignorado;
  final VoidCallback onIgnorar, onBorrar;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(onPressed: onIgnorar, child: Text(ignorado ? 'Volver a contar' : 'Ignorar')),
          TextButton(
            onPressed: onBorrar,
            child: Text('Borrar', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      );
}
