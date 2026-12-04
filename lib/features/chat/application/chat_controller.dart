import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../data/http_chat_repository.dart';
import '../domain/chat_message.dart';
import '../domain/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return HttpChatRepository(
    client: ref.watch(apiHttpClientProvider),
    baseUri: ref.watch(apiBaseUriProvider),
  );
});

final chatMessagesProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isSending = false,
    this.error,
  });

  final List<ChatMessage> messages;
  final bool isSending;
  final String? error;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isSending,
    String? error,
    bool clearError = false,
  }) => ChatState(
    messages: messages ?? this.messages,
    isSending: isSending ?? this.isSending,
    error: clearError ? null : error ?? this.error,
  );
}

class ChatController extends Notifier<ChatState> {
  ChatCancellationToken? _activeCancellation;

  @override
  ChatState build() => const ChatState();

  Future<void> send(String text, {required ChatLanguage language}) async {
    final message = text.trim();
    if (message.isEmpty || state.isSending) return;

    final messages = [
      ...state.messages,
      ChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        text: message,
        role: ChatRole.user,
      ),
    ];
    await _requestReply(messages, language);
  }

  Future<void> retry({required ChatLanguage language}) async {
    if (state.isSending ||
        state.messages.isEmpty ||
        state.messages.last.role != ChatRole.user) {
      return;
    }
    await _requestReply(state.messages, language);
  }

  void cancel() {
    final cancellation = _activeCancellation;
    if (cancellation == null) return;
    cancellation.cancel();
    _activeCancellation = null;
    state = state.copyWith(isSending: false, clearError: true);
  }

  Future<void> _requestReply(
    List<ChatMessage> messages,
    ChatLanguage language,
  ) async {
    final cancellation = ChatCancellationToken();
    _activeCancellation = cancellation;
    state = state.copyWith(
      messages: messages,
      isSending: true,
      clearError: true,
    );

    try {
      final reply = await ref
          .read(chatRepositoryProvider)
          .replyTo(
            messages: messages,
            language: language,
            cancellation: cancellation,
          );
      if (_activeCancellation != cancellation || cancellation.isCancelled) {
        return;
      }
      state = state.copyWith(
        messages: [
          ...messages,
          ChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            text: reply,
            role: ChatRole.assistant,
          ),
        ],
        isSending: false,
      );
    } on ChatApiException catch (exception) {
      if (_activeCancellation != cancellation || cancellation.isCancelled) {
        return;
      }
      state = state.copyWith(
        messages: messages,
        isSending: false,
        error: exception.message,
      );
    } on Exception {
      if (_activeCancellation != cancellation || cancellation.isCancelled) {
        return;
      }
      state = state.copyWith(
        messages: messages,
        isSending: false,
        error:
            'Could not reach the chat service. Check your connection and retry.',
      );
    } finally {
      if (_activeCancellation == cancellation) _activeCancellation = null;
    }
  }
}
