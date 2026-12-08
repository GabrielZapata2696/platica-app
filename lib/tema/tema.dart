import 'package:flutter/material.dart';

/// Radios de esquina. Úsalos en vez de números sueltos.
abstract final class Radios {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 28.0;
}

/// Colores con significado financiero; cambian entre claro y oscuro.
@immutable
class ColoresDinero extends ThemeExtension<ColoresDinero> {
  const ColoresDinero({
    required this.ingreso,
    required this.ahorro,
    required this.ok,
    required this.cerca,
    required this.excedido,
  });

  final Color ingreso, ahorro, ok, cerca, excedido;

  static const claro = ColoresDinero(
    ingreso: Color(0xFF2E7D32),
    ahorro: Color(0xFF1565C0),
    ok: Color(0xFF2E7D32),
    cerca: Color(0xFFB26A00),
    excedido: Color(0xFFBA1A1A),
  );

  static const oscuro = ColoresDinero(
    ingreso: Color(0xFF81C784),
    ahorro: Color(0xFF90CAF9),
    ok: Color(0xFF81C784),
    cerca: Color(0xFFFFB74D),
    excedido: Color(0xFFFFB4AB),
  );

  @override
  ColoresDinero copyWith({Color? ingreso, Color? ahorro, Color? ok, Color? cerca, Color? excedido}) =>
      ColoresDinero(
        ingreso: ingreso ?? this.ingreso,
        ahorro: ahorro ?? this.ahorro,
        ok: ok ?? this.ok,
        cerca: cerca ?? this.cerca,
        excedido: excedido ?? this.excedido,
      );

  @override
  ColoresDinero lerp(ColoresDinero? other, double t) {
    if (other == null) return this;
    return ColoresDinero(
      ingreso: Color.lerp(ingreso, other.ingreso, t)!,
      ahorro: Color.lerp(ahorro, other.ahorro, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      cerca: Color.lerp(cerca, other.cerca, t)!,
      excedido: Color.lerp(excedido, other.excedido, t)!,
    );
  }
}

/// `context.dinero.ingreso`, `context.dinero.excedido`…
extension TemaContexto on BuildContext {
  ColoresDinero get dinero => Theme.of(this).extension<ColoresDinero>()!;
}

/// Estilos de monto: peso fijo y cifras tabulares para que las columnas alineen.
extension EstilosMonto on TextTheme {
  TextStyle get monto => (bodyLarge ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  TextStyle get montoMedio => (titleMedium ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  TextStyle get montoGrande => (displaySmall ?? const TextStyle()).copyWith(
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

const _semilla = Color(0xFF1F8A70);

ThemeData construirTema(Brightness brillo) {
  final esquema = ColorScheme.fromSeed(seedColor: _semilla, brightness: brillo);
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Radios.md),
    borderSide: BorderSide.none,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    extensions: [brillo == Brightness.dark ? ColoresDinero.oscuro : ColoresDinero.claro],
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: esquema.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radios.md)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radios.sm)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radios.lg)),
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radios.lg)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: esquema.surfaceContainerHighest.withValues(alpha: 0.5),
      border: borde,
      enabledBorder: borde,
      focusedBorder: borde.copyWith(
        borderSide: BorderSide(color: esquema.primary, width: 2),
      ),
      errorBorder: borde.copyWith(borderSide: BorderSide(color: esquema.error)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    // Gesto de atrás con vista previa (Android 14+).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
    ),
  );
}
