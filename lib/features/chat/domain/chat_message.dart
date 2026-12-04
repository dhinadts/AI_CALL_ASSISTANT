enum ChatRole { user, assistant }

enum ChatLanguage { automatic, english, tamil }

extension ChatLanguageCode on ChatLanguage {
  String get apiCode => switch (this) {
    ChatLanguage.automatic => 'auto',
    ChatLanguage.english => 'en',
    ChatLanguage.tamil => 'ta',
  };
}

class ChatMessage {
  const ChatMessage({required this.id, required this.text, required this.role});

  final String id;
  final String text;
  final ChatRole role;
}
