import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../dominio/montos_coloquiales.dart';
import 'clave_local.dart';

// ── Clave de Gemini (cifrada en el teléfono) ────────────────────────────────
const _almacen = FlutterSecureStorage();

/// La pegada en Cuenta manda; si no hay, se usa la incrustada en clave_local.dart.
Future<String?> leerClave() async {
  final guardada = await _almacen.read(key: 'gemini_key');
  if (guardada != null && guardada.isNotEmpty) return guardada;
  return claveLocal.isEmpty ? null : claveLocal;
}

Future<void> guardarClave(String clave) =>
    _almacen.write(key: 'gemini_key', value: clave.trim());
Future<void> borrarClave() => _almacen.delete(key: 'gemini_key');

const _modelos = ['gemini-3.5-flash-lite', 'gemini-3.1-flash-lite'];

/// Modelo elegido en ajustes (si hay) seguido de los de respaldo.
Future<List<String>> modelosGemini() async => [
  ?await db.leerAjuste('modelo_ia'),
  ..._modelos,
];

/// Error legible para mostrar tal cual en pantalla.
class IaError implements Exception {
  IaError(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Movimiento que la IA entendió; la persona lo revisa y confirma antes de guardarlo.
/// `monto` va en pesos (COP) o centavos (USD); null si no se mencionó.
class MovimientoPropuesto {
  MovimientoPropuesto({
    required this.tipo,
    required this.descripcion,
    required this.moneda,
    required this.fecha,
    this.monto,
    this.categoriaId,
    this.porConfirmar = false,
  });
  String tipo;
  String descripcion;
  String moneda;
  DateTime fecha;
  int? monto;
  int? categoriaId;
  bool porConfirmar;
  bool deFoto = false; // se leyó de la foto de un recibo
}

/// Única puerta a la IA: texto libre → movimientos propuestos.
/// Para cambiar de proveedor solo se reemplaza esta función.
Future<List<MovimientoPropuesto>> extraerGastos(
  String texto,
  List<Categoria> categorias, {
  Uint8List? imagen,
}) async {
  final clave = await leerClave();
  if (clave == null || clave.isEmpty) {
    throw IaError('Falta la clave de Gemini. Pégala en la pestaña Cuenta.');
  }
  final ahora = DateTime.now();
  // Modelos -lite: probados con salida JSON y responden en 1-3 s. Los flash grandes y el
  // alias gemini-flash-latest daban 503 por alta demanda. Si falla uno, se prueba el siguiente.
  final guardado = await db.leerAjuste('modelo_ia');
  final modelos = [?guardado, ..._modelos];
  final cuerpo = jsonEncode({
    'systemInstruction': {
      'parts': [
        {'text': _instrucciones(ahora, categorias)},
      ],
    },
    'contents': [
      {
        'role': 'user',
        'parts': imagen == null
            ? [
                {'text': normalizarMontos(texto)},
              ]
            : [
                {
                  'inlineData': {
                    'mimeType': mimeDe(imagen),
                    'data': base64Encode(imagen),
                  },
                },
                {
                  'text':
                      'Esta es la foto de un recibo o factura. Extrae el gasto.',
                },
              ],
      },
    ],
    'generationConfig': {
      'responseMimeType': 'application/json',
      'responseSchema': _esquema,
      'temperature': 0,
    },
  });

  return parsearRespuesta(
    await llamarGemini(cuerpo, clave, modelos),
    categorias,
    ahora,
  );
}

/// Una sola llamada a Gemini con respaldo entre modelos y errores legibles. Devuelve el cuerpo 200.
/// La comparten la extracción de gastos y el asistente.
Future<String> llamarGemini(
  String cuerpo,
  String clave,
  List<String> modelos,
) async {
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    var estado = 0;
    var respuesta = '';
    for (final modelo in modelos) {
      try {
        final req = await cliente.postUrl(
          Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$modelo:generateContent',
          ),
        );
        req.headers
          ..set('x-goog-api-key', clave)
          ..contentType = ContentType.json;
        req.add(utf8.encode(cuerpo));
        final res = await req.close().timeout(const Duration(seconds: 20));
        estado = res.statusCode;
        respuesta = await res.transform(utf8.decoder).join();
      } on TimeoutException {
        estado = 504; // se prueba el siguiente modelo
      }
      // Saturado, caído o con el modelo retirado: probar el siguiente.
      if (const [404, 500, 503, 504].contains(estado)) continue;
      break;
    }
    switch (estado) {
      case 200:
        return respuesta;
      case 429:
        throw IaError(
          'Se acabó la cuota gratuita de Gemini por ahora. Anótalo a mano o intenta en un rato.',
        );
      case 400 || 401 || 403 when respuesta.contains('API key'):
        throw IaError(
          'La clave de Gemini no es válida. Revísala en la pestaña Cuenta.',
        );
      case 503 || 504:
        throw IaError(
          'Gemini está saturado en este momento. Intenta de nuevo en unos segundos.',
        );
      default:
        throw IaError('Gemini respondió con error $estado. Intenta de nuevo.');
    }
  } on SocketException {
    throw IaError('Sin conexión a internet. Anótalo a mano.');
  } finally {
    cliente.close();
  }
}

/// Tipo de imagen por sus primeros bytes; JPEG si no reconoce otro.
String mimeDe(Uint8List b) {
  if (b.length > 3 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47) {
    return 'image/png';
  }
  if (b.length > 11 &&
      b[8] == 0x57 &&
      b[9] == 0x45 &&
      b[10] == 0x42 &&
      b[11] == 0x50) {
    return 'image/webp';
  }
  return 'image/jpeg';
}

/// Convierte la respuesta cruda de Gemini en movimientos. Pura, para poder probarla.
List<MovimientoPropuesto> parsearRespuesta(
  String respuestaJson,
  List<Categoria> categorias,
  DateTime ahora,
) {
  try {
    final partes =
        jsonDecode(respuestaJson)['candidates'][0]['content']['parts'] as List;
    final salida = partes.map((p) => p['text'] ?? '').join();
    final lista = jsonDecode(salida)['movimientos'] as List;
    return [
      for (final m in lista)
        _movimiento(m as Map<String, dynamic>, categorias, ahora),
    ];
  } on IaError {
    rethrow;
  } catch (_) {
    throw IaError(
      'Gemini no devolvió un resultado que pueda leer. Intenta de nuevo.',
    );
  }
}

MovimientoPropuesto _movimiento(
  Map<String, dynamic> m,
  List<Categoria> cats,
  DateTime ahora,
) {
  final tipo = const ['gasto', 'ingreso', 'ahorro'].contains(m['tipo'])
      ? m['tipo'] as String
      : 'gasto';
  final moneda = m['moneda'] == 'USD' ? 'USD' : 'COP';
  final bruto = m['monto'] as num?;
  final monto = bruto == null
      ? null
      : (moneda == 'USD' ? (bruto * 100).round() : bruto.round());
  final nombre = (m['categoria'] as String?)?.toLowerCase();
  final cat = tipo != 'gasto'
      ? null
      : cats.where((c) => c.nombre.toLowerCase() == nombre).firstOrNull ??
            cats.where((c) => c.nombre == 'Otros').firstOrNull;
  return MovimientoPropuesto(
    tipo: tipo,
    descripcion: ((m['descripcion'] as String?) ?? '').trim(),
    moneda: moneda,
    monto: monto,
    categoriaId: cat?.id,
    fecha: _fecha(m['fecha'], m['hora'], ahora),
    // Un COP menor a $1.000 casi siempre es «20» dicho por «20 mil»: se pide confirmar.
    porConfirmar: monto != null && moneda == 'COP' && monto < 1000,
  );
}

DateTime _fecha(Object? f, Object? h, DateTime ahora) {
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final d = f is String ? DateTime.tryParse(f) : null;
  final dia = d == null ? hoy : DateTime(d.year, d.month, d.day);
  final hm = h is String ? RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(h) : null;
  final hora = hm == null ? null : int.parse(hm[1]!);
  final minuto = hm == null ? null : int.parse(hm[2]!);
  final r = (hora != null && hora < 24 && minuto! < 60)
      ? DateTime(dia.year, dia.month, dia.day, hora, minuto)
      : (dia == hoy ? ahora : DateTime(dia.year, dia.month, dia.day, 12));
  return r.isAfter(ahora) ? ahora : r; // un gasto no ocurre en el futuro
}

String _instrucciones(DateTime ahora, List<Categoria> categorias) {
  final cuando = DateFormat(
    "EEEE d 'de' MMMM 'de' y, HH:mm",
    'es_CO',
  ).format(ahora);
  final cats = categorias.map((c) => c.nombre).join(', ');
  return '''
Eres el asistente de una app de control de gastos personales en Colombia.
Extrae TODOS los movimientos de dinero que menciona la persona. Responde solo con el JSON del esquema.
Ahora es $cuando (zona horaria America/Bogota).

Reglas:
- tipo: "gasto" (compró, pagó, gastó), "ingreso" (le pagaron, recibió, cobró) o "ahorro" (ahorró, apartó).
- monto: número en la moneda indicada, sin símbolos ni separadores de miles. Si dicen números en letras, conviértelos ("quince mil" = 15000, "veinte lucas" = 20000; "lucas" son miles y "palo" es un millón). Si no hay monto, null. Nunca inventes montos.
- moneda: "COP" por defecto; "USD" solo si dicen dólares o USD.
- descripcion: corta, con mayúscula inicial (por ejemplo "Cena", "Café", "Taxi a la oficina").
- categoria: exactamente una de [$cats] para los gastos; null para ingresos y ahorros.
- fecha: yyyy-MM-dd resuelta desde ahora ("ayer", "el viernes" = el más reciente que ya pasó, "hoy"); null si no la mencionan.
- hora: HH:mm en 24 horas; null si no la mencionan. "Ayer a las 9 gasté en la cena" es 21:00.
- Si recibes la foto de un recibo o factura: devuelve UN solo gasto con el TOTAL pagado (no subtotales ni la propina por separado), descripcion = nombre del comercio, y la fecha y hora impresas si se leen. Los recibos colombianos usan punto como separador de miles: "8.400" es 8400. Si no puedes leer el total, monto null.
Un mensaje puede traer varios movimientos: devuelve uno por cada uno. Si no hay ninguno, lista vacía.
''';
}

const _esquema = {
  'type': 'OBJECT',
  'properties': {
    'movimientos': {
      'type': 'ARRAY',
      'items': {
        'type': 'OBJECT',
        'properties': {
          'tipo': {
            'type': 'STRING',
            'enum': ['gasto', 'ingreso', 'ahorro'],
          },
          'descripcion': {'type': 'STRING'},
          'monto': {'type': 'NUMBER', 'nullable': true},
          'moneda': {
            'type': 'STRING',
            'enum': ['COP', 'USD'],
          },
          'categoria': {'type': 'STRING', 'nullable': true},
          'fecha': {'type': 'STRING', 'nullable': true},
          'hora': {'type': 'STRING', 'nullable': true},
        },
        'required': ['tipo', 'descripcion', 'moneda'],
      },
    },
  },
  'required': ['movimientos'],
};
