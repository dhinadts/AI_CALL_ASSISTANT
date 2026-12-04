abstract interface class SpeechRecognitionAdapter {
  Future<String?> listen({
    required String? localeId,
    required void Function(String text) onPartialResult,
  });

  Future<void> stop();
}

abstract interface class TextToSpeechAdapter {
  Future<void> speak(String text, {String? localeId});
  Future<void> stop();
}

class VoiceAdapterException implements Exception {
  const VoiceAdapterException(this.message);

  final String message;

  @override
  String toString() => message;
}
