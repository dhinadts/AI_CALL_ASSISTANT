import 'package:flutter_tts/flutter_tts.dart';

import '../domain/voice_adapters.dart';

class NativeTextToSpeechAdapter implements TextToSpeechAdapter {
  NativeTextToSpeechAdapter({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  @override
  Future<void> speak(String text, {String? localeId}) async {
    if (localeId != null) {
      final available = await _tts.isLanguageAvailable(localeId);
      if (available != true) {
        throw VoiceAdapterException(
          'Text-to-speech is not available for $localeId on this device.',
        );
      }
      await _tts.setLanguage(localeId);
    }
    await _tts.awaitSpeakCompletion(true);
    final result = await _tts.speak(text);
    if (result != 1) {
      throw const VoiceAdapterException('Text-to-speech could not start.');
    }
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}
