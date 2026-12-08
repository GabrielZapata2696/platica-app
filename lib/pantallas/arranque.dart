import 'package:flutter/material.dart';

import '../data/repositorio.dart';
import '../tema/espacio.dart';
import '../tema/tema.dart';

/// Pantalla de carga: abre la base de datos y calienta los datos antes de mostrar `child`.
/// Dura al menos 1,8 s para que no parpadee, y pasa a la app con un fundido.
class Arranque extends StatefulWidget {
  const Arranque({super.key, required this.child});
  final Widget child;

  @override
  State<Arranque> createState() => _ArranqueState();
}

class _ArranqueState extends State<Arranque> {
  bool _listo = false;

  @override
  void initState() {
    super.initState();
    Future.wait<Object?>([
      repo.leerAjuste('tema'),
      repo.categoriasVisibles(),
      Future<void>.delayed(const Duration(milliseconds: 1800)),
    ]).whenComplete(() {
      // Si la base falla, la app igual abre y cada pantalla muestra su propio error.
      if (mounted) setState(() => _listo = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _listo ? widget.child : const _Carga(),
      );
}

class _Carga extends StatelessWidget {
  const _Carga();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      key: const ValueKey('carga'),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(shape: BoxShape.circle, color: tema.colorScheme.primary),
            child: Icon(Icons.savings_outlined, size: 44, color: tema.colorScheme.onPrimary),
          ),
          const SizedBox(height: Espacio.lg),
          Text('Platica', style: tema.textTheme.headlineMedium),
          const SizedBox(height: Espacio.xl),
          SizedBox(
            width: 120,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Radios.sm),
              child: const LinearProgressIndicator(),
            ),
          ),
        ]),
      ),
    );
  }
}
