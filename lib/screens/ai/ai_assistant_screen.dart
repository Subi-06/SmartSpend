import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/ai_provider.dart';
import '../../widgets/chat_bubble.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage([String? customText]) {
    final text = customText ?? _messageController.text;
    if (text.trim().isEmpty) return;

    ref.read(aiChatProvider.notifier).sendChatMessage(text);
    _messageController.clear();
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chatMessages = ref.watch(aiChatProvider);

    // Auto-scroll on new message
    ref.listen(aiChatProvider, (previous, next) {
      if (next.length != previous?.length) {
        _scrollToBottom();
      }
    });

    final suggestions = [
      'Where am I overspending?',
      'Can I buy a laptop for \$800?',
      'What is my daily limit?',
      'Give me saving tips.',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartSpend AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: 'Clear Chat',
            onPressed: () {
              ref.read(aiChatProvider.notifier).clearChat();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Chat Log
            Expanded(
              child: chatMessages.isEmpty
                  ? const Center(child: Text('Say hello to SmartSpend AI!'))
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      itemCount: chatMessages.length,
                      itemBuilder: (context, index) {
                        final msg = chatMessages[index];
                        return ChatBubble(
                          text: msg.text,
                          isUser: msg.isUser,
                          timestamp: msg.timestamp,
                        );
                      },
                    ),
            ),

            // Suggestions List
            Container(
              height: 46,
              padding: const EdgeInsets.only(bottom: 8),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                scrollDirection: Axis.horizontal,
                itemCount: suggestions.length,
                itemBuilder: (context, index) {
                  final suggestion = suggestions[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: ActionChip(
                      label: Text(suggestion, style: const TextStyle(fontSize: 12)),
                      backgroundColor: theme.brightness == Brightness.dark
                          ? theme.colorScheme.surface
                          : Colors.grey[100],
                      onPressed: () => _sendMessage(suggestion),
                    ),
                  );
                },
              ),
            ),

            // Input Row
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Ask about expenses, budget...',
                        hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        fillColor: theme.brightness == Brightness.dark
                            ? theme.colorScheme.surface
                            : Colors.grey[200],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: theme.colorScheme.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: () => _sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
