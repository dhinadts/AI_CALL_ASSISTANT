import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ai_call_assistant/features/chat/data/http_chat_repository.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_message.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_repository.dart';

void main() {
  test(
    'sends bilingual turns to the configured endpoint without a provider key',
    () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response.bytes(
          utf8.encode(jsonEncode({'reply': 'வணக்கம்'})),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final repository = HttpChatRepository(
        client: client,
        baseUri: Uri.parse('https://chat.example.test/api/'),
      );

      final reply = await repository.replyTo(
        messages: const [
          ChatMessage(id: 'user-1', text: 'வணக்கம்', role: ChatRole.user),
        ],
        language: ChatLanguage.tamil,
        cancellation: ChatCancellationToken(),
      );

      expect(reply, 'வணக்கம்');
      expect(capturedRequest.url.path, '/api/chat');
      expect(capturedRequest.headers, isNot(contains('authorization')));
      expect(jsonDecode(capturedRequest.body), {
        'language': 'ta',
        'messages': [
          {'role': 'user', 'content': 'வணக்கம்'},
        ],
      });
    },
  );

  test('maps upstream HTTP failures into a retryable chat error', () async {
    final client = MockClient((_) async => http.Response('Rate limited', 429));
    addTearDown(client.close);
    final repository = HttpChatRepository(
      client: client,
      baseUri: Uri.parse('https://chat.example.test/api/'),
    );

    await expectLater(
      repository.replyTo(
        messages: const [
          ChatMessage(id: 'user-1', text: 'Hello', role: ChatRole.user),
        ],
        language: ChatLanguage.english,
        cancellation: ChatCancellationToken(),
      ),
      throwsA(
        isA<ChatApiException>().having(
          (error) => error.message,
          'message',
          contains('busy'),
        ),
      ),
    );
  });
}
