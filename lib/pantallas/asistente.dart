import 'package:flutter/material.dart';

import '../data/repositorio.dart';
import '../dominio/contexto_asistente.dart';
import '../dominio/periodo.dart';
import '../ia/asistente_ia.dart';
import '../ia/extraer_gastos.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';
import '../util/haptica.dart';

Future<void> abrirAsistente(BuildContext context) async {
  if (!await _aceptoAviso(context) || !context.mounted) return;
  await Navigator.of(context).push(_transicion(const _Asistente()));
}

/// Entra deslizando desde abajo con fundido y sale haciendo lo inverso.
Route<void> _transicion(Widget pantalla) => PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => pantalla,
      transitionsBuilder: (_, animacion, _, hijo) {
        final curva = CurvedAnimation(
            parent: animacion, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return FadeTransition(
          opacity: curva,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(curva),
            child: hijo,
          ),
        );
      },
    );

/// Primera vez: avisa que un resumen de los movimientos sale del teléfono hacia Google.
Future<bool> _aceptoAviso(BuildContext context) async {
  if (await repo.leerAjuste('aviso_asistente') == '1') return true;
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Antes de preguntar'),
      content: const Text(
        'Para responder, el asistente envía a Google (Gemini) un resumen de tus movimientos '
        'de este mes y el anterior: montos, descripciones y categorías. En el nivel gratuito '
        'Google puede usar lo que envíes.\n\nEl asistente solo lee; no cambia tus datos.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Entendido')),
      ],
    ),
  );
  if (ok == true) await repo.guardarAjuste('aviso_asistente', '1');
  return ok == true;
}

const _sugerencias = [
  '¿En qué gasté más este mes?',
  '¿Cómo voy comparado con el mes pasado?',
  '¿Cuánto gasté en total esta semana?',
];

class _Asistente extends StatefulWidget {
  const _Asistente();

  @override
  State<_Asistente> createState() => _AsistenteState();
}

class _AsistenteState extends State<_Asistente> {
  final _texto = TextEditingController();
  final _scroll = ScrollController();
  final _turnos = <Turno>[];
  bool _pensando = false;
  int _version = 0; // sube al cancelar: la respuesta tardía se descarta

  @override
  void dispose() {
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<String> _contexto() async {
    final p = Periodo.de(DateTime.now());
    final actual = await repo.watchGastos(desde: p.inicio, hasta: p.fin).first;
    final previo =
        await repo.watchGastos(desde: p.anterior.inicio, hasta: p.inicio).first;
    return contextoAsistente(
      actual: actual,
      previo: previo,
      categorias: await repo.categoriasVisibles(),
      ahora: DateTime.now(),
    );
  }

  Future<void> _enviar(String pregunta) async {
    final q = pregunta.trim();
    if (q.isEmpty || _pensando) return;
    Haptica.seleccion();
    final mia = ++_version;
    setState(() {
      _turnos.add((rol: 'user', texto: q));
      _pensando = true;
      _texto.clear();
    });
    _alFinal();
    String respuesta;
    try {
      respuesta = await preguntarAlAsistente(List.of(_turnos), await _contexto());
    } on IaError catch (e) {
      respuesta = e.mensaje;
    } catch (_) {
      respuesta = 'No pude responder ahora. Intenta de nuevo.';
    }
    if (!mounted || mia != _version) return;
    setState(() {
      _turnos.add((rol: 'model', texto: respuesta));
      _pensando = false;
    });
    _alFinal();
  }

  void _cancelar() => setState(() {
        _version++;
        _pensando = false;
        _turnos.removeLast(); // la pregunta sin respuesta
      });

  void _alFinal() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Asistente')),
      body: Column(children: [
        Expanded(
          child: _turnos.isEmpty
              ? ListView(padding: Espacio.pagina, children: [
                  Text('Pregúntame por tus gastos', style: tema.textTheme.titleMedium),
                  const SizedBox(height: Espacio.sm),
                  Text('Respondo con lo que ya registraste; no invento cifras.',
                      style: tema.textTheme.bodyMedium
                          ?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: Espacio.lg),
                  Wrap(spacing: Espacio.sm, runSpacing: Espacio.sm, children: [
                    for (final s in _sugerencias)
                      ActionChip(label: Text(s), onPressed: () => _enviar(s)),
                  ]),
                ])
              : ListView(
                  controller: _scroll,
                  padding: Espacio.pagina,
                  children: [
                    for (final t in _turnos) _Burbuja(t),
                    if (_pensando)
                      Row(children: [
                        const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: Espacio.sm),
                        const Text('Pensando…'),
                        const Spacer(),
                        TextButton(onPressed: _cancelar, child: const Text('Cancelar')),
                      ]),
                  ],
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Espacio.lg, Espacio.sm, Espacio.sm, Espacio.sm),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _texto,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _enviar,
                  decoration: const InputDecoration(hintText: 'Escribe tu pregunta'),
                ),
              ),
              IconButton.filled(
                tooltip: 'Enviar',
                onPressed: _pensando ? null : () => _enviar(_texto.text),
                icon: const Icon(Icons.send),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja(this.turno);
  final Turno turno;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final mia = turno.rol == 'user';
    return Align(
      alignment: mia ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: Espacio.sm),
        padding: const EdgeInsets.symmetric(horizontal: Espacio.lg, vertical: Espacio.md),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: mia ? tema.colorScheme.primaryContainer : tema.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Radios.md),
        ),
        child: SelectableText(turno.texto,
            style: tema.textTheme.bodyLarge?.copyWith(
                color: mia ? tema.colorScheme.onPrimaryContainer : tema.colorScheme.onSurface)),
      ),
    );
  }
}
