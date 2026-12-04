import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_call_assistant/features/chat/application/chat_controller.dart';
import 'package:ai_call_assistant/features/chat/data/http_chat_repository.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_message.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_repository.dart';

void main() {
  test('shows loading and appends the backend reply', () async {
    final reply = Completer<String>();
    final repository = _FakeChatRepository((_, _, _) => reply.future);
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final request = container
        .read(chatMessagesProvider.notifier)
        .send('வணக்கம்', language: ChatLanguage.tamil);

    expect(container.read(chatMessagesProvider).isSending, isTrue);
    reply.complete('வணக்கம், எவ்வாறு உதவலாம்?');
    await request;

    final state = container.read(chatMessagesProvider);
    expect(state.isSending, isFalse);
    expect(state.messages, hasLength(2));
    expect(state.messages.last.text, 'வணக்கம், எவ்வாறு உதவலாம்?');
  });

  test('retains the user message and retries a failed request', () async {
    var attempts = 0;
    final repository = _FakeChatRepository((_, _, _) async {
      attempts++;
      if (attempts == 1) throw const ChatApiException('Temporary failure.');
      return 'Recovered reply';
    });
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final controller = container.read(chatMessagesProvider.notifier);

    await controller.send('Hello', language: ChatLanguage.english);
    expect(container.read(chatMessagesProvider).error, 'Temporary failure.');
    expect(container.read(chatMessagesProvider).messages, hasLength(1));

    await controller.retry(language: ChatLanguage.english);
    final state = container.read(chatMessagesProvider);
    expect(state.error, isNull);
    expect(state.messages.last.text, 'Recovered reply');
    expect(attempts, 2);
  });

  test('cancels the active request without showing an error', () async {
    final repository = _FakeChatRepository((_, _, cancellation) async {
      await cancellation.onCancel;
      throw const ChatApiException('Request aborted.');
    });
    final container = ProviderContainer.test(
      overrides: [chatRepositoryProvider.overrideWithValue(repository)],
    );
    final controller = container.read(chatMessagesProvider.notifier);
    final request = controller.send(
      'Cancel me',
      language: ChatLanguage.automatic,
    );

    controller.cancel();
    await request;

    final state = container.read(chatMessagesProvider);
    expect(state.isSending, isFalse);
    expect(state.error, isNull);
    expect(state.messages.single.text, 'Cancel me');
  });
}

typedef _ReplyHandler =
    Future<String> Function(
      List<ChatMessage> messages,
      ChatLanguage language,
      ChatCancellationToken cancellation,
    );

class _FakeChatRepository implements ChatRepository {
  _FakeChatRepository(this._handler);

  final _ReplyHandler _handler;

  @override
  Future<String> replyTo({
    required List<ChatMessage> messages,
    required ChatLanguage language,
    required ChatCancellationToken cancellation,
  }) => _handler(messages, language, cancellation);
}
