import 'package:speech_to_text/speech_to_text.dart';

/// Dictado: envuelve `speech_to_text` y elige el locale es_CO (o cualquier es).
class ServicioVoz {
  final _stt = SpeechToText();

  Future<bool> iniciar({required void Function(String) onError, required void Function(bool) onEscuchando}) =>
      _stt.initialize(
        onError: (e) => onError(e.errorMsg),
        onStatus: (s) => onEscuchando(s == 'listening'),
      );

  Future<void> escuchar({
    required void Function(String texto, bool fin) onTexto,
    required void Function(double nivel) onNivel,
  }) async {
    final locales = await _stt.locales();
    final es = locales.where((l) => l.localeId.replaceAll('-', '_').toLowerCase() == 'es_co').firstOrNull ??
        locales.where((l) => l.localeId.toLowerCase().startsWith('es')).firstOrNull;
    await _stt.listen(
      onResult: (r) => onTexto(r.recognizedWords, r.finalResult),
      onSoundLevelChange: onNivel,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        localeId: es?.localeId,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> detener() => _stt.stop();
  Future<void> cancelar() => _stt.cancel();
}
