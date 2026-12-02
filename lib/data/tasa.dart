import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';

import 'db.dart';

/// Tasa USD→COP del día (API pública sin key), con caché diaria en `ajustes`.
/// Sin conexión devuelve la última guardada; null si nunca hubo una.
Future<double?> tasaUsdCop() async {
  final hoy = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final guardada = await db.leerAjuste('tasa_usd_cop');
  if (guardada != null && await db.leerAjuste('tasa_fecha') == hoy) {
    return double.tryParse(guardada);
  }
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await cliente.getUrl(Uri.parse('https://open.er-api.com/v6/latest/USD'));
    final res = await req.close().timeout(const Duration(seconds: 10));
    final json = jsonDecode(await res.transform(utf8.decoder).join());
    final tasa = (json['rates']['COP'] as num).toDouble();
    await db.guardarAjuste('tasa_usd_cop', '$tasa');
    await db.guardarAjuste('tasa_fecha', hoy);
    return tasa;
  } catch (_) {
    return guardada == null ? null : double.tryParse(guardada);
  } finally {
    cliente.close();
  }
}
