import 'dart:convert';

import 'extraer_gastos.dart';

/// Un turno de la conversación. `rol` es 'user' o 'model' (como espera Gemini).
typedef Turno = ({String rol, String texto});

/// Responde preguntas sobre los gastos usando solo `contexto`. No modifica ningún dato.
Future<String> preguntarAlAsistente(List<Turno> historial, String contexto) async {
  final clave = await leerClave();
  if (clave == null || clave.isEmpty) {
    throw IaError('Falta la clave de Gemini. Pégala en la pestaña Cuenta.');
  }
  final cuerpo = jsonEncode({
    'systemInstruction': {
      'parts': [
        {
          'text': 'Eres el asistente de Platica, una app de gastos personales. Responde en español, '
              'breve y claro, usando SOLO los datos de abajo. Si la respuesta no está en los datos, '
              'dilo; no inventes cifras. Montos en pesos colombianos con separador de miles.\n\n$contexto'
        }
      ]
    },
    'contents': [
      for (final t in historial)
        {
          'role': t.rol,
          'parts': [
            {'text': t.texto}
          ]
        }
    ],
    'generationConfig': {'temperature': 0.3},
  });
  final res = jsonDecode(await llamarGemini(cuerpo, clave, await modelosGemini()));
  final texto = (res['candidates'] as List?)?.firstOrNull?['content']?['parts']?[0]?['text'];
  if (texto is! String || texto.trim().isEmpty) {
    throw IaError('Gemini no devolvió respuesta. Intenta de nuevo.');
  }
  return texto.trim();
}
