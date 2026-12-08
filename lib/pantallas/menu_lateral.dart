import 'package:flutter/material.dart';

import '../data/repositorio.dart';
import '../dominio/tema_modo.dart';
import '../tema/espacio.dart';
import 'asistente.dart';
import 'categorias.dart';
import 'graficos.dart';
import 'metas.dart';
import 'tour.dart';

const versionApp = '1.0.0'; // mantener igual que `version:` en pubspec.yaml

/// Menú lateral. Cada ítem cierra el menú y luego navega.
class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key, required this.irACuenta});
  final VoidCallback irACuenta;

  /// Cierra el menú y ejecuta `accion` con el contexto de la pantalla (no el del menú, que muere).
  void _ir(BuildContext context, void Function(BuildContext) accion) {
    final raiz = Navigator.of(context).context;
    Navigator.of(context).pop();
    accion(raiz);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    Widget item(IconData i, String t, void Function(BuildContext) f) =>
        ListTile(
          leading: Icon(i),
          title: Text(t),
          onTap: () => _ir(context, f),
        );
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Espacio.xl,
                Espacio.xl,
                Espacio.xl,
                Espacio.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Platica', style: tema.textTheme.headlineSmall),
                  StreamBuilder<String?>(
                    stream: repo.watchAjuste('nombre'),
                    builder: (_, n) => Text(
                      n.data == null || n.data!.isEmpty
                          ? 'Tus gastos, al día'
                          : n.data!,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            item(Icons.auto_awesome_outlined, 'Asistente', abrirAsistente),
          item(Icons.pie_chart_outline, 'Gráficos', abrirGraficos),
          item(Icons.category_outlined, 'Categorías', abrirCategorias),
            item(Icons.flag_outlined, 'Metas', abrirMetas),
            item(Icons.person_outline, 'Cuenta y ajustes', (_) => irACuenta()),
            item(
              Icons.help_outline,
              'Cómo funciona',
              (c) => abrirTour(c, marcarVisto: false),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(Espacio.lg),
              child: StreamBuilder<String?>(
                stream: repo.watchAjuste('tema'),
                builder: (_, t) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tema', style: tema.textTheme.titleSmall),
                    const SizedBox(height: Espacio.sm),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_outlined),
                            label: Text('Claro'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_outlined),
                            label: Text('Oscuro'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_outlined),
                            label: Text('Auto'),
                          ),
                        ],
                        selected: {modoDeTema(t.data)},
                        onSelectionChanged: (s) =>
                            repo.guardarAjuste('tema', switch (s.first) {
                              ThemeMode.light => 'claro',
                              ThemeMode.dark => 'oscuro',
                              _ => 'sistema',
                            }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(),
            item(
              Icons.info_outline,
              'Acerca de',
              (c) => showAboutDialog(
                context: c,
                applicationName: 'Platica',
                applicationVersion: versionApp,
                applicationLegalese:
                    'Control de gastos personal. Tus datos viven solo en este teléfono.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
