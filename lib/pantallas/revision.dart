import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/tasa.dart';
import '../dominio/moneda.dart';
import '../ia/extraer_gastos.dart';

/// Revisión de lo que entendió la IA: nada se guarda hasta confirmar aquí.
Future<void> abrirRevision(
        BuildContext context, List<MovimientoPropuesto> items, List<Categoria> categorias) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _Revision(items: items, categorias: categorias),
    );

class _Revision extends StatefulWidget {
  const _Revision({required this.items, required this.categorias});
  final List<MovimientoPropuesto> items;
  final List<Categoria> categorias;

  @override
  State<_Revision> createState() => _RevisionState();
}

class _RevisionState extends State<_Revision> {
  late final List<MovimientoPropuesto> _items = List.of(widget.items);
  double? _tasa;

  bool get _hayUsd => _items.any((m) => m.moneda == 'USD');

  bool get _valido =>
      _items.isNotEmpty &&
      _items.every((m) =>
          (m.monto ?? 0) > 0 &&
          !m.porConfirmar &&
          (m.tipo != 'gasto' || m.categoriaId != null)) &&
      (!_hayUsd || (_tasa ?? 0) > 0);

  @override
  void initState() {
    super.initState();
    if (_hayUsd) {
      tasaUsdCop().then((t) {
        if (mounted) setState(() => _tasa = t);
      });
    }
  }

  Future<void> _guardar() async {
    await db.batch((b) => b.insertAll(db.gastos, [
          for (final m in _items)
            GastosCompanion.insert(
              tipo: m.tipo,
              descripcion: m.descripcion.isEmpty
                  ? (widget.categorias.where((c) => c.id == m.categoriaId).firstOrNull?.nombre ??
                      (m.tipo == 'ingreso' ? 'Ingreso' : 'Ahorro'))
                  : m.descripcion,
              montoOriginal: m.monto!,
              moneda: Value(m.moneda),
              tasaACop: Value(m.moneda == 'USD' ? _tasa! : 1.0),
              montoCop: m.moneda == 'USD' ? aCop(m.monto!, _tasa!) : m.monto!,
              categoriaId: Value(m.categoriaId),
              fecha: m.fecha,
            ),
        ]));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Esto entendí', style: tema.textTheme.titleLarge),
          Text('Revisa y corrige antes de guardar.', style: tema.textTheme.bodySmall),
          const SizedBox(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final m in _items)
                  _Tarjeta(
                    key: ObjectKey(m),
                    m: m,
                    categorias: widget.categorias,
                    onCambio: () => setState(() {}),
                    onBorrar: () => setState(() => _items.remove(m)),
                  ),
              ],
            ),
          ),
          if (_hayUsd && (_tasa ?? 0) <= 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Falta la tasa USD → COP. Conéctate a internet para cargarla.',
                  style: TextStyle(color: tema.colorScheme.error)),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _valido ? _guardar : null,
            child: Text(_items.length == 1 ? 'Guardar' : 'Guardar ${_items.length}'),
          ),
        ],
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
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

  bool get _usd => m.moneda == 'USD';

  String get _montoTexto {
    final v = m.monto;
    if (v == null) return '';
    return _usd ? '${v ~/ 100},${(v % 100).toString().padLeft(2, '0')}' : '$v';
  }

  String get _fechaTexto {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final dia = DateUtils.dateOnly(m.fecha);
    final etiqueta = dia == hoy
        ? 'Hoy'
        : dia == hoy.subtract(const Duration(days: 1))
            ? 'Ayer'
            : DateFormat('d MMM', 'es_CO').format(m.fecha);
    return '$etiqueta · ${DateFormat.Hm().format(m.fecha)}';
  }

  Future<void> _elegirFecha(BuildContext context) async {
    final d = await showDatePicker(
      context: context,
      initialDate: m.fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null || !context.mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(m.fecha));
    if (t == null) return;
    m.fecha = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    onCambio();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final etiquetaTipo = switch (m.tipo) { 'ingreso' => 'Ingreso', 'ahorro' => 'Ahorro', _ => null };
    return Card(
      elevation: 0,
      color: m.porConfirmar ? tema.colorScheme.errorContainer : tema.colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.deFoto)
              Row(children: [
                Icon(Icons.document_scanner, size: 14, color: tema.colorScheme.primary),
                const SizedBox(width: 4),
                Text('leído de la foto',
                    style: tema.textTheme.labelSmall?.copyWith(color: tema.colorScheme.primary)),
              ]),
            Row(children: [
              Expanded(
                child: TextFormField(
                  initialValue: m.descripcion,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Descripción',
                    prefixText: etiquetaTipo == null ? null : '$etiquetaTipo · ',
                  ),
                  onChanged: (v) => m.descripcion = v.trim(),
                ),
              ),
              IconButton(onPressed: onBorrar, icon: const Icon(Icons.close), tooltip: 'Quitar'),
            ]),
            Row(children: [
              SizedBox(
                width: 150,
                child: TextFormField(
                  initialValue: _montoTexto,
                  keyboardType: TextInputType.numberWithOptions(decimal: _usd),
                  inputFormatters: [
                    _usd
                        ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                        : FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    prefixText: _usd ? r'US$ ' : r'$ ',
                    helperText: (m.monto ?? 0) > 0 ? formatear(m.monto!, m.moneda) : 'Falta el monto',
                  ),
                  onChanged: (v) {
                    m.monto = _usd ? parsearCentavos(v) : int.tryParse(v);
                    m.porConfirmar = false; // si lo tocó, ya lo revisó
                    onCambio();
                  },
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _elegirFecha(context),
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(_fechaTexto),
              ),
            ]),
            if (m.tipo == 'gasto')
              DropdownButton<int>(
                value: categorias.any((c) => c.id == m.categoriaId) ? m.categoriaId : null,
                hint: const Text('Categoría'),
                isExpanded: true,
                items: [
                  for (final c in categorias) DropdownMenuItem(value: c.id, child: Text(c.nombre)),
                ],
                onChanged: (id) {
                  m.categoriaId = id;
                  onCambio();
                },
              ),
            if (m.porConfirmar)
              Row(children: [
                Expanded(
                  child: Text(
                    '¿Seguro que son ${formatear(m.monto!, 'COP')}? Si querías decir miles, corrígelo.',
                    style: tema.textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    m.porConfirmar = false;
                    onCambio();
                  },
                  child: const Text('Está bien'),
                ),
              ]),
          ],
        ),
      ),
    );
  }
}
