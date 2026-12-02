import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'pantallas/barra_captura.dart';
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
    return MaterialApp(
      title: 'Platica',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F8A70)),
        useMaterial3: true,
      ),
      locale: const Locale('es', 'CO'),
      supportedLocales: const [Locale('es', 'CO')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Shell(),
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

  static const _pendiente = Center(child: Text('Próximamente'));

  @override
  Widget build(BuildContext context) {
    final paginas = [const Inicio(), const Movimientos(), _pendiente, const Cuenta()];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(child: paginas[_i]),
          if (_i < 3) const BarraCaptura(), // Inicio, Movimientos y Gráficos
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.credit_card), label: 'Movimientos'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Gráficos'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Cuenta'),
        ],
      ),
    );
  }
}
