import 'dart:async';

import 'chat_message.dart';

class ChatCancellationToken {
  final _completer = Completer<void>();
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;
  Future<void> get onCancel => _completer.future;

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    _completer.complete();
  }
}

abstract interface class ChatRepository {
  Future<String> replyTo({
    required List<ChatMessage> messages,
    required ChatLanguage language,
    required ChatCancellationToken cancellation,
  });
}
