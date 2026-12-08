import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/repositorio.dart';
import 'dominio/tour.dart';
import 'dominio/tema_modo.dart';
import 'pantallas/arranque.dart';
import 'pantallas/barra_captura.dart';
import 'pantallas/menu_lateral.dart';
import 'pantallas/tour.dart';
import 'tema/tema.dart';
import 'pantallas/cuenta.dart';
import 'pantallas/inicio.dart';
import 'pantallas/movimientos.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_CO');
  runApp(const PlaticaApp());
}

class PlaticaApp extends StatelessWidget {
  const PlaticaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: repo.watchAjuste('tema'),
      builder: (_, t) => MaterialApp(
        title: 'Platica',
        debugShowCheckedModeBanner: false,
        theme: construirTema(Brightness.light),
        darkTheme: construirTema(Brightness.dark),
        themeMode: modoDeTema(t.data),
        locale: const Locale('es', 'CO'),
        supportedLocales: const [Locale('es', 'CO')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Arranque(child: Shell()),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;
  bool _barra = true;

  static const _paginas = [Inicio(), Movimientos(), Cuenta()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tourInicial());
  }

  /// Primer arranque: muestra el tour una vez; «Ir a Cuenta» abre esa pestaña.
  Future<void> _tourInicial() async {
    if (!debeMostrarTour(await repo.leerAjuste(claveTourVisto)) || !mounted) {
      return;
    }
    final salida = await abrirTour(context);
    if (salida == SalidaTour.irACuenta && mounted) setState(() => _i = 2);
  }

  /// Baja el scroll → oculta la barra de captura; sube → reaparece.
  /// Cada página filtra por índice: las pestañas ocultas siguen montadas y no deben afectar la barra.
  Widget _pagina(int idx) => NotificationListener<Notification>(
    onNotification: (n) {
      if (idx != _i) return false;
      if (n is ScrollMetricsNotification) {
        // Si la lista deja de ser desplazable, la barra no puede quedar oculta.
        if (!_barra &&
            n.metrics.axis == Axis.vertical &&
            n.metrics.maxScrollExtent <= 0) {
          setState(() => _barra = true);
        }
      } else if (n is UserScrollNotification &&
          n.metrics.axis == Axis.vertical &&
          n.direction != ScrollDirection.idle) {
        final visible = n.direction == ScrollDirection.forward;
        if (visible != _barra) setState(() => _barra = visible);
      }
      return false;
    },
    child: _paginas[idx],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: MenuLateral(irACuenta: () => setState(() => _i = 2)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _i,
                children: [
                  for (var i = 0; i < _paginas.length; i++) _pagina(i),
                ],
              ),
            ),
            if (_i < 2) BarraCaptura(visible: _barra), // Inicio y Movimientos
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() {
          _i = i;
          _barra = true;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.credit_card_outlined),
            selectedIcon: Icon(Icons.credit_card),
            label: 'Movimientos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Cuenta',
          ),
        ],
      ),
    );
  }
}
