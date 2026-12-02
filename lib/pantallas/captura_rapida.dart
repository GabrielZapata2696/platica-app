import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/tasa.dart';
import '../dominio/iconos.dart';
import '../dominio/moneda.dart';

/// Hoja inferior para crear o editar un movimiento (RF-02).
Future<void> abrirCaptura(BuildContext context, {Gasto? editar}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _Captura(editar: editar),
  );
}

class _Captura extends StatefulWidget {
  const _Captura({this.editar});
  final Gasto? editar;

  @override
  State<_Captura> createState() => _CapturaState();
}

class _CapturaState extends State<_Captura> {
  late String _tipo = widget.editar?.tipo ?? 'gasto';
  late String _moneda = widget.editar?.moneda ?? 'COP';
  late final _monto = TextEditingController(text: _montoInicial());
  late final _desc = TextEditingController(text: widget.editar?.descripcion ?? '');
  late final _tasa = TextEditingController(
      text: widget.editar?.moneda == 'USD' ? '${widget.editar!.tasaACop}' : '');
  late int? _categoriaId = widget.editar?.categoriaId;
  late DateTime _fecha = widget.editar?.fecha ?? DateTime.now();
  late final Future<List<Categoria>> _categorias = (db.select(db.categorias)
        ..where((c) => c.oculta.equals(false))
        ..orderBy([(c) => OrderingTerm.asc(c.orden)]))
      .get();

  String _montoInicial() {
    final e = widget.editar;
    if (e == null) return '';
    if (e.moneda != 'USD') return '${e.montoOriginal}';
    return '${e.montoOriginal ~/ 100},${(e.montoOriginal % 100).toString().padLeft(2, '0')}';
  }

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
    setState(() => _tasa.text = t.toStringAsFixed(2));
  }

  void _cambiarMoneda(String m) {
    setState(() {
      _moneda = m;
      _monto.clear(); // evita leer dólares como pesos o al revés
    });
    if (m == 'USD' && _tasa.text.isEmpty) _pedirTasa();
  }

  Future<void> _elegirFecha() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_fecha));
    if (t == null) return;
    setState(() => _fecha = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _guardar(List<Categoria> cats) async {
    final nombreCat = cats.where((c) => c.id == _categoriaId).firstOrNull?.nombre;
    final desc = _desc.text.trim().isEmpty
        ? (nombreCat ?? (_tipo == 'ingreso' ? 'Ingreso' : 'Ahorro'))
        : _desc.text.trim();
    final cat = _tipo == 'gasto' ? _categoriaId : null;
    final tasa = _moneda == 'USD' ? _tasaNum! : 1.0;
    final e = widget.editar;
    if (e == null) {
      await db.into(db.gastos).insert(GastosCompanion.insert(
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
      await db.update(db.gastos).replace(e.copyWith(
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
    if (mounted) Navigator.pop(context);
  }

  Future<void> _ignorar() async {
    final e = widget.editar!;
    await (db.update(db.gastos)..where((g) => g.id.equals(e.id)))
        .write(GastosCompanion(ignorado: Value(!e.ignorado)));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _borrar() async {
    await (db.delete(db.gastos)..where((g) => g.id.equals(widget.editar!.id))).go();
    if (mounted) Navigator.pop(context);
  }

  String get _fechaTexto {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final dia = DateUtils.dateOnly(_fecha);
    final etiqueta = dia == hoy
        ? 'Hoy'
        : dia == hoy.subtract(const Duration(days: 1))
            ? 'Ayer'
            : DateFormat('d MMM', 'es_CO').format(_fecha);
    return '$etiqueta · ${DateFormat.Hm().format(_fecha)}';
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.editar;
    final usd = _moneda == 'USD';
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: FutureBuilder<List<Categoria>>(
        future: _categorias,
        builder: (context, snap) {
          final cats = snap.data ?? const <Categoria>[];
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'gasto', label: Text('Gasto')),
                    ButtonSegment(value: 'ingreso', label: Text('Ingreso')),
                    ButtonSegment(value: 'ahorro', label: Text('Ahorro')),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: (s) => setState(() => _tipo = s.first),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    DropdownButton<String>(
                      value: _moneda,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'COP', child: Text('COP')),
                        DropdownMenuItem(value: 'USD', child: Text('USD')),
                      ],
                      onChanged: (m) => _cambiarMoneda(m!),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _monto,
                        autofocus: e == null,
                        keyboardType: TextInputType.numberWithOptions(decimal: usd),
                        inputFormatters: [
                          usd
                              ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                              : FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: Theme.of(context).textTheme.headlineMedium,
                        decoration: InputDecoration(
                            prefixText: usd ? r'US$ ' : r'$ ', hintText: '0'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                if (usd) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _tasa,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    decoration: InputDecoration(
                      labelText: 'Tasa USD → COP',
                      helperText: _valor > 0 && (_tasaNum ?? 0) > 0
                          ? '= ${formatear(_montoCop, 'COP')}'
                          : 'Escríbela si no cargó sola',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: _desc,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Descripción (opcional)'),
                ),
                if (_tipo == 'gasto') ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final c in cats)
                        ChoiceChip(
                          avatar: Icon(iconos[c.icono], size: 18, color: Color(c.color)),
                          label: Text(c.nombre),
                          selected: _categoriaId == c.id,
                          onSelected: (_) => setState(() => _categoriaId = c.id),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _elegirFecha,
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(_fechaTexto),
                  ),
                ),
                FilledButton(
                  onPressed: _valido ? () => _guardar(cats) : null,
                  child: const Text('Guardar'),
                ),
                if (e != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                          onPressed: _ignorar,
                          child: Text(e.ignorado ? 'Volver a contar' : 'Ignorar')),
                      TextButton(
                        onPressed: _borrar,
                        child: Text('Borrar',
                            style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
