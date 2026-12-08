import 'package:intl/intl.dart';

final _pesos = NumberFormat('#,##0', 'es_CO');
final _dolares = NumberFormat('#,##0.00', 'es_CO');

/// COP en pesos enteros (`$ 12.500`); USD en centavos (`USD 20,50`).
String formatear(int monto, String moneda) {
  final signo = monto < 0 ? '-' : '';
  final m = monto.abs();
  return moneda == 'USD'
      ? '${signo}USD ${_dolares.format(m / 100)}'
      : '$signo\$ ${_pesos.format(m)}';
}

/// "20", "20,5" o "20.50" → centavos (2000, 2050, 2050). null si no es válido.
int? parsearCentavos(String s) {
  final m = RegExp(r'^(\d+)(?:[.,](\d{0,2}))?$').firstMatch(s.trim());
  if (m == null) return null;
  final frac = (m.group(2) ?? '').padRight(2, '0');
  return int.parse(m.group(1)!) * 100 + int.parse(frac);
}

/// Centavos de USD → pesos COP enteros con la tasa dada.
int aCop(int centavosUsd, double tasa) => (centavosUsd * tasa / 100).round();

/// Monto como lo escribe el usuario en un campo: COP `12500`, USD `20,50`.
String montoATexto(int monto, String moneda) =>
    moneda == 'USD' ? '${monto ~/ 100},${(monto % 100).toString().padLeft(2, '0')}' : '$monto';
