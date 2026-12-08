import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/repositorio.dart';
import '../dominio/moneda.dart';
import '../tema/espacio.dart';
import '../util/haptica.dart';
import '../widgets/campo_monto.dart';
import '../widgets/estados.dart';
import '../widgets/hoja.dart';

/// Metas de ahorro: cada una con lo que quieres apartar al mes (RF-09).
Future<void> abrirMetas(BuildContext context) =>
    mostrarHoja<void>(context, (_) => const _Metas());

class _Metas extends StatefulWidget {
  const _Metas();

  @override
  State<_Metas> createState() => _MetasState();
}

class _MetasState extends State<_Metas> {
  final _metas = repo.watchMetas();
  bool _editando = false;
  Meta? _meta; // null + _editando = nueva
  Meta? _borrada; // pendiente de "Deshacer" (aviso dentro de la hoja)

  void _editar([Meta? m]) => setState(() {
        _editando = true;
        _meta = m;
        _borrada = null;
      });

  void _volver() => setState(() => _editando = false);

  Future<void> _borrar(Meta m) async {
    Haptica.alerta();
    await repo.borrarMeta(m.id);
    if (mounted) setState(() => _borrada = m);
  }

  Future<void> _deshacer() async {
    final m = _borrada!;
    setState(() => _borrada = null);
    await repo.restaurarMeta(m);
  }

  @override
  Widget build(BuildContext context) {
    return HojaBase(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _editando
            ? _FormMeta(key: ValueKey(_meta?.id ?? -1), meta: _meta, alTerminar: _volver)
            : _Lista(
                key: const ValueKey('lista'),
                metas: _metas,
                borrada: _borrada,
                onEditar: _editar,
                onBorrar: _borrar,
                onDeshacer: _deshacer),
      ),
    );
  }
}

class _Lista extends StatelessWidget {
  const _Lista(
      {super.key,
      required this.metas,
      required this.borrada,
      required this.onEditar,
      required this.onBorrar,
      required this.onDeshacer});
  final Stream<List<Meta>> metas;
  final Meta? borrada;
  final VoidCallback onDeshacer;
  final void Function([Meta? m]) onEditar;
  final ValueChanged<Meta> onBorrar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return StreamBuilder<List<Meta>>(
      stream: metas,
      builder: (context, snap) {
        final lista = snap.data ?? const <Meta>[];
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Metas de ahorro', style: tema.textTheme.titleLarge),
          Text('Lo que quieres apartar cada mes. Registra el ahorro como un movimiento de tipo Ahorro.',
              style: tema.textTheme.bodySmall),
          const SizedBox(height: Espacio.sm),
          if (snap.hasError)
            const EstadoError()
          else if (snap.hasData && lista.isEmpty)
            const EstadoVacio(icono: Icons.savings_outlined, titulo: 'Aún no tienes metas'),
          for (final m in lista)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m.nombre),
              subtitle: Text('${formatear(m.aporteMensual, 'COP')} al mes'),
              onTap: () => onEditar(m),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Borrar meta',
                onPressed: () => onBorrar(m),
              ),
            ),
          if (borrada != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Meta borrada'),
              trailing: TextButton(onPressed: onDeshacer, child: const Text('Deshacer')),
            ),
          const SizedBox(height: Espacio.sm),
          FilledButton.icon(
            onPressed: onEditar,
            icon: const Icon(Icons.add),
            label: const Text('Nueva meta'),
          ),
        ]);
      },
    );
  }
}

class _FormMeta extends StatefulWidget {
  const _FormMeta({super.key, required this.meta, required this.alTerminar});
  final Meta? meta;
  final VoidCallback alTerminar;

  @override
  State<_FormMeta> createState() => _FormMetaState();
}

class _FormMetaState extends State<_FormMeta> {
  late final _nombre = TextEditingController(text: widget.meta?.nombre ?? '');
  late final _aporte =
      TextEditingController(text: widget.meta == null ? '' : '${widget.meta!.aporteMensual}');

  @override
  void dispose() {
    _nombre.dispose();
    _aporte.dispose();
    super.dispose();
  }

  bool get _valido => _nombre.text.trim().isNotEmpty && (int.tryParse(_aporte.text) ?? 0) > 0;

  Future<void> _guardar() async {
    final n = _nombre.text.trim();
    final a = int.tryParse(_aporte.text) ?? 0;
    if (!_valido) return;
    final m = widget.meta;
    if (m == null) {
      await repo.crearMeta(n, a);
    } else {
      await repo.actualizarMeta(m.copyWith(nombre: n, aporteMensual: a));
    }
    Haptica.confirmar();
    if (mounted) widget.alTerminar();
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(widget.meta == null ? 'Nueva meta' : 'Editar meta', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: Espacio.lg),
      TextField(
        controller: _nombre,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Nombre (ej: Viaje, Fondo de emergencia)'),
      ),
      const SizedBox(height: Espacio.md),
      CampoMonto(controller: _aporte, moneda: 'COP', helperText: 'Cuánto apartar al mes'),
      const SizedBox(height: Espacio.lg),
      Row(children: [
        Expanded(child: TextButton(onPressed: widget.alTerminar, child: const Text('Cancelar'))),
        const SizedBox(width: Espacio.sm),
        Expanded(
          child: ListenableBuilder(
            listenable: Listenable.merge([_nombre, _aporte]),
            builder: (_, _) => FilledButton(
                onPressed: _valido ? _guardar : null, child: const Text('Guardar')),
          ),
        ),
      ]),
    ]);
  }
}
