import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/native_speech_recognition_adapter.dart';
import '../data/native_text_to_speech_adapter.dart';
import '../domain/voice_adapters.dart';

final speechRecognitionAdapterProvider = Provider<SpeechRecognitionAdapter>(
  (ref) => NativeSpeechRecognitionAdapter(),
);

final textToSpeechAdapterProvider = Provider<TextToSpeechAdapter>(
  (ref) => NativeTextToSpeechAdapter(),
);
