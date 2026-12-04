import 'dart:async';

import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../domain/voice_adapters.dart';

class NativeSpeechRecognitionAdapter implements SpeechRecognitionAdapter {
  NativeSpeechRecognitionAdapter({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  Future<bool>? _initialization;
  Completer<String?>? _activeResult;
  String _latestWords = '';

  Future<bool> _initialize() => _initialization ??= _speech.initialize(
    onError: (error) {
      final result = _activeResult;
      if (result != null && !result.isCompleted) {
        result.completeError(VoiceAdapterException(error.errorMsg));
      }
    },
    onStatus: (status) {
      if (status != SpeechToText.doneStatus &&
          status != SpeechToText.notListeningStatus) {
        return;
      }
      final result = _activeResult;
      if (result != null && !result.isCompleted) {
        result.complete(_latestWords.isEmpty ? null : _latestWords);
      }
    },
    options: [SpeechToText.androidNoBluetooth],
  );

  @override
  Future<String?> listen({
    required String? localeId,
    required void Function(String text) onPartialResult,
  }) async {
    if (!await _initialize()) {
      throw const VoiceAdapterException(
        'Speech recognition is unavailable or microphone permission was denied.',
      );
    }
    if (_speech.isListening) await _speech.cancel();

    final result = Completer<String?>();
    _activeResult = result;
    _latestWords = '';
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
        autoPunctuation: true,
      ),
      onResult: (SpeechRecognitionResult recognition) {
        _latestWords = recognition.recognizedWords;
        onPartialResult(_latestWords);
        if (recognition.finalResult && !result.isCompleted) {
          result.complete(_latestWords.isEmpty ? null : _latestWords);
        }
      },
    );

    try {
      return await result.future.timeout(
        const Duration(seconds: 50),
        onTimeout: () async {
          await _speech.stop();
          return _latestWords.isEmpty ? null : _latestWords;
        },
      );
    } finally {
      if (_activeResult == result) _activeResult = null;
      if (_speech.isListening) await _speech.stop();
    }
  }

  @override
  Future<void> stop() async {
    await _speech.stop();
    final result = _activeResult;
    if (result != null && !result.isCompleted) {
      result.complete(_latestWords.isEmpty ? null : _latestWords);
    }
  }
}
