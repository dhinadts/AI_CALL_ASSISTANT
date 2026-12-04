import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_call_assistant/features/chat/application/chat_controller.dart';
import 'package:ai_call_assistant/features/chat/application/voice_providers.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_message.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_repository.dart';
import 'package:ai_call_assistant/features/chat/domain/voice_adapters.dart';
import 'package:ai_call_assistant/main.dart';

void main() {
  testWidgets('dictation enters the composer and replies use the TTS adapter', (
    tester,
  ) async {
    final speech = _FakeSpeechRecognitionAdapter();
    final tts = _FakeTextToSpeechAdapter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(_FakeChatRepository()),
          speechRecognitionAdapterProvider.overrideWithValue(speech),
          textToSpeechAdapterProvider.overrideWithValue(tts),
        ],
        child: const DhinadtsApp(),
      ),
    );

    await tester.tap(find.text('AI chat').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('தமிழ்'));
    await tester.tap(find.byTooltip('Dictate message'));
    await tester.pumpAndSettle();

    expect(speech.requestedLocale, 'ta-IN');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'வணக்கம்',
    );

    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Read reply aloud'));
    await tester.pumpAndSettle();

    expect(tts.spokenText, 'பதில்');
    expect(tts.spokenLocale, 'ta-IN');
  });

  testWidgets('voice permission failure leaves typed chat available', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(_FakeChatRepository()),
          speechRecognitionAdapterProvider.overrideWithValue(
            _FakeSpeechRecognitionAdapter(
              error: 'Microphone permission was denied.',
            ),
          ),
          textToSpeechAdapterProvider.overrideWithValue(
            _FakeTextToSpeechAdapter(),
          ),
        ],
        child: const DhinadtsApp(),
      ),
    );

    await tester.tap(find.text('AI chat').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Dictate message'));
    await tester.pumpAndSettle();
    expect(find.text('Microphone permission was denied.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Typed fallback');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('Typed fallback'), findsOneWidget);
    expect(find.text('பதில்'), findsOneWidget);
  });
}

class _FakeSpeechRecognitionAdapter implements SpeechRecognitionAdapter {
  _FakeSpeechRecognitionAdapter({this.error});

  final String? error;
  String? requestedLocale;

  @override
  Future<String?> listen({
    required String? localeId,
    required void Function(String text) onPartialResult,
  }) async {
    if (error != null) throw VoiceAdapterException(error!);
    requestedLocale = localeId;
    onPartialResult('வணக்கம்');
    return 'வணக்கம்';
  }

  @override
  Future<void> stop() async {}
}

class _FakeTextToSpeechAdapter implements TextToSpeechAdapter {
  String? spokenText;
  String? spokenLocale;

  @override
  Future<void> speak(String text, {String? localeId}) async {
    spokenText = text;
    spokenLocale = localeId;
  }

  @override
  Future<void> stop() async {}
}

class _FakeChatRepository implements ChatRepository {
  @override
  Future<String> replyTo({
    required List<ChatMessage> messages,
    required ChatLanguage language,
    required ChatCancellationToken cancellation,
  }) async => 'பதில்';
}
