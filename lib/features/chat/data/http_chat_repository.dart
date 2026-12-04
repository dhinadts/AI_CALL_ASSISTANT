import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/chat_message.dart';
import '../domain/chat_repository.dart';

class ChatApiException implements Exception {
  const ChatApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class HttpChatRepository implements ChatRepository {
  const HttpChatRepository({required this.client, required this.baseUri});

  final http.Client client;
  final Uri baseUri;

  @override
  Future<String> replyTo({
    required List<ChatMessage> messages,
    required ChatLanguage language,
    required ChatCancellationToken cancellation,
  }) async {
    final request =
        http.AbortableRequest(
            'POST',
            baseUri.resolve('chat'),
            abortTrigger: cancellation.onCancel,
          )
          ..headers['content-type'] = 'application/json'
          ..body = jsonEncode({
            'language': language.apiCode,
            'messages': messages
                .map(
                  (message) => {
                    'role': message.role.name,
                    'content': message.text,
                  },
                )
                .toList(growable: false),
          });

    final streamedResponse = await client.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ChatApiException(_messageForStatus(response.statusCode));
    }

    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic> || payload['reply'] is! String) {
      throw const ChatApiException(
        'The chat service returned an invalid response.',
      );
    }
    final reply = (payload['reply'] as String).trim();
    if (reply.isEmpty) {
      throw const ChatApiException('The chat service returned an empty reply.');
    }
    return reply;
  }

  String _messageForStatus(int statusCode) => switch (statusCode) {
    400 => 'That message could not be sent. Check it and try again.',
    429 => 'The chat service is busy. Please retry in a moment.',
    503 => 'The AI service is unavailable. Please try again later.',
    _ => 'The chat request failed ($statusCode). Please retry.',
  };
}
