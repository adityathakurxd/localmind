import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../chat_controller.dart';
import 'answer_grounding.dart';

class MessageList extends StatelessWidget {
  const MessageList({
    required this.messages,
    required this.isGenerating,
    super.key,
  });

  final List<ChatMessage> messages;
  final bool isGenerating;

  @override
  Widget build(BuildContext context) {
    // Reversed so the newest message stays pinned to the bottom while
    // tokens stream in.
    return ListView.builder(
      reverse: true,
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[messages.length - 1 - index];
        final isPending = isGenerating && index == 0 && message.text.isEmpty;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: MessageBubble(message: message, isPending: isPending),
        );
      },
    );
  }
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.message,
    this.isPending = false,
    super.key,
  });

  final ChatMessage message;
  final bool isPending;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final background = message.isUser
        ? AppColors.surfaceMuted
        : AppColors.background;
    final foreground = message.isError
        ? colorScheme.error
        : colorScheme.onSurface;

    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppTheme.radius * 1.4),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isPending)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                SelectableText(
                  message.text,
                  style: TextStyle(color: foreground, height: 1.45),
                ),
              if (!message.isUser && !message.isError) ...[
                const SizedBox(height: 10),
                AnswerGrounding(message: message),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
