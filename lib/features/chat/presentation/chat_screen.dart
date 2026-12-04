import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/chat_controller.dart';
import '../application/voice_providers.dart';
import '../domain/chat_message.dart';
import '../domain/voice_adapters.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  ChatLanguage _language = ChatLanguage.automatic;
  bool _isListening = false;
  String? _speakingMessageId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatMessagesProvider);
    final messages = chatState.messages;
    return Column(
      children: [
        const _PageHeader(
          title: 'AI conversation',
          eyebrow: 'CHAT · தமிழ் + ENGLISH',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: SegmentedButton<ChatLanguage>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ChatLanguage.automatic, label: Text('Auto')),
              ButtonSegment(
                value: ChatLanguage.english,
                label: Text('English'),
              ),
              ButtonSegment(value: ChatLanguage.tamil, label: Text('தமிழ்')),
            ],
            selected: {_language},
            onSelectionChanged: chatState.isSending
                ? null
                : (selection) => setState(() => _language = selection.first),
          ),
        ),
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.forum_outlined,
                          size: 34,
                          color: Color(0xFF315F75),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'What is on your mind?',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Send a message in English or Tamil to start a conversation.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  itemCount: messages.length + (chatState.isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == messages.length) {
                      return const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    final message = messages[index];
                    final isUser = message.role == ChatRole.user;
                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: isUser
                              ? const Color(0xFF182A2A)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: isUser
                            ? Text(
                                message.text,
                                style: const TextStyle(color: Colors.white),
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      message.text,
                                      style: const TextStyle(
                                        color: Color(0xFF182A2A),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: _speakingMessageId == message.id
                                        ? 'Stop speaking'
                                        : 'Read reply aloud',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _speak(message),
                                    icon: Icon(
                                      _speakingMessageId == message.id
                                          ? Icons.stop_rounded
                                          : Icons.volume_up_outlined,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
        ),
        if (chatState.error case final error?)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEE8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: Color(0xFFB6402D),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(error)),
                  TextButton(
                    onPressed: () => _retry(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  enabled: !chatState.isSending,
                  decoration: InputDecoration(
                    hintText: 'Write a message…',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: _isListening ? 'Stop dictation' : 'Dictate message',
                onPressed: chatState.isSending ? null : _toggleDictation,
                icon: Icon(
                  _isListening ? Icons.stop_circle_outlined : Icons.mic_none,
                  color: _isListening ? const Color(0xFFB6402D) : null,
                ),
              ),
              IconButton.filled(
                tooltip: chatState.isSending
                    ? 'Cancel response'
                    : 'Send message',
                onPressed: chatState.isSending ? _cancel : _sendMessage,
                style: IconButton.styleFrom(
                  backgroundColor: chatState.isSending
                      ? const Color(0xFF52615D)
                      : const Color(0xFFB6402D),
                  foregroundColor: Colors.white,
                ),
                icon: Icon(
                  chatState.isSending
                      ? Icons.close_rounded
                      : Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _sendMessage() {
    final message = _controller.text;
    if (message.trim().isEmpty) return;
    _controller.clear();
    ref.read(chatMessagesProvider.notifier).send(message, language: _language);
  }

  void _retry() {
    ref.read(chatMessagesProvider.notifier).retry(language: _language);
  }

  void _cancel() {
    ref.read(chatMessagesProvider.notifier).cancel();
  }

  Future<void> _toggleDictation() async {
    final adapter = ref.read(speechRecognitionAdapterProvider);
    if (_isListening) {
      await adapter.stop();
      return;
    }

    setState(() => _isListening = true);
    try {
      final recognizedText = await adapter.listen(
        localeId: switch (_language) {
          ChatLanguage.automatic => null,
          ChatLanguage.english => 'en-US',
          ChatLanguage.tamil => 'ta-IN',
        },
        onPartialResult: (text) {
          if (!mounted) return;
          _controller.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        },
      );
      if (recognizedText != null && recognizedText.isNotEmpty && mounted) {
        _controller.value = TextEditingValue(
          text: recognizedText,
          selection: TextSelection.collapsed(offset: recognizedText.length),
        );
      }
    } on VoiceAdapterException catch (error) {
      if (mounted) _showVoiceMessage(error.message);
    } on Exception {
      if (mounted) {
        _showVoiceMessage('Voice input is unavailable. You can still type.');
      }
    } finally {
      if (mounted) setState(() => _isListening = false);
    }
  }

  Future<void> _speak(ChatMessage message) async {
    final adapter = ref.read(textToSpeechAdapterProvider);
    if (_speakingMessageId == message.id) {
      await adapter.stop();
      if (mounted) setState(() => _speakingMessageId = null);
      return;
    }

    setState(() => _speakingMessageId = message.id);
    try {
      await adapter.speak(
        message.text,
        localeId: switch (_language) {
          ChatLanguage.automatic => null,
          ChatLanguage.english => 'en-US',
          ChatLanguage.tamil => 'ta-IN',
        },
      );
    } on VoiceAdapterException catch (error) {
      if (mounted) _showVoiceMessage(error.message);
    } on Exception {
      if (mounted) _showVoiceMessage('Voice output is unavailable.');
    } finally {
      if (mounted) setState(() => _speakingMessageId = null);
    }
  }

  void _showVoiceMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.title, required this.eyebrow});

  final String title;
  final String eyebrow;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: Color(0xFFB6402D),
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 7),
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
      ],
    ),
  );
}
