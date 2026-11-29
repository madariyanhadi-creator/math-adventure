import 'package:flutter_tts/flutter_tts.dart';

/// Instruksi suara. Untuk sementara memakai TTS Bahasa Indonesia bawaan Android
/// (berjalan offline bila paket suara Indonesia sudah terpasang di tablet).
/// Nanti bisa diganti rekaman suara tanpa mengubah pemanggil.
class VoiceService {
  final FlutterTts _tts = FlutterTts();
  bool enabled = true;
  bool _ready = false;

  Future<void> init() async {
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.1);
      await _tts.awaitSpeakCompletion(false);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> speak(String text) async {
    if (!enabled || !_ready || text.isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
