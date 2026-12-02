# Platica — contexto para Claude

App Flutter (Android primero) de control de gastos personales de Gabriel, inspirada en "Bolsaro". Sin banco ni sincronización; todo local. Habla con Gabriel en español.

## Estado
Código rescatado el 2026-12-01 desde el historial de sesiones de Claude (la carpeta original se perdió). Se reprodujeron las escrituras/ediciones de la sesión del 27–30 nov 2026; `flutter test` (19) y `flutter analyze` pasan, salvo un aviso de `onReorder` obsoleto en `categorias.dart`.
- **Hecho (fases 1–4 del plan):** base de datos, captura rápida, movimientos, inicio con periodos, COP/USD con tasa, IA con texto/voz/foto de recibo y pantalla de revisión.
- **Parcial (fase 5):** topes por categoría (`presupuesto.dart`), editor de categorías y metas. **Falta:** gráficos (`fl_chart` no está agregado).
- **Parcial (fase 6):** pantalla Cuenta existe; falta verificar exportar CSV, borrar datos, ícono/splash y APK release.
- Es posible que falten dos cambios a `pantallas/categorias.dart` (reordenar) que se perdieron por disco lleno en la sesión original.

## Decisiones técnicas
- Estado: `setState` + `ChangeNotifier`. Sin Riverpod/Bloc.
- BD: `drift` (SQLite). **Montos en enteros** (COP en pesos, USD en centavos); nunca `double`. Código generado: `dart run build_runner build --delete-conflicting-outputs`.
- IA: Gemini (nivel gratuito) detrás de una sola función, `lib/ia/extraer_gastos.dart`. Texto e imagen comparten esquema JSON. Nada se guarda sin confirmar en la pantalla de revisión.
- Voz: `speech_to_text`, locale `es_CO`. Fotos: `image_picker`. Formato: `intl` con `es_CO` (en `pubspec.yaml` `intl: any` por conflicto con `flutter_localizations`).
- Zona horaria: `America/Bogota`. Montos coloquiales («lucas», «mil», «palo») en `lib/dominio/montos_coloquiales.dart`.
- Tests solo de lógica con dinero y parseo (periodos, presupuesto, moneda, montos, extracción).

## Estructura
`lib/data` (db, tasa) · `lib/dominio` (periodo, presupuesto, moneda, resumen, montos_coloquiales, iconos) · `lib/ia` · `lib/pantallas` · `test/`.

## Clave de Gemini
`lib/ia/clave_local.dart` **no está en git** (está en `.gitignore`). Sin ese archivo no compila: copia `lib/ia/clave_local.dart.example` a `clave_local.dart` y pon tu clave (o déjala vacía y pégala en la pantalla Cuenta). No subas la clave ni la imprimas. Quien tenga el APK puede extraerla de ahí.

## Comandos
```
export PATH="$HOME/flutter/bin:$PATH"
flutter pub get && dart run build_runner build --delete-conflicting-outputs
flutter analyze && flutter test
flutter run            # emulador o celular
flutter build apk --release
```
