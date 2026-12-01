import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/format_date.dart';
import '../../../services/database/conversation_store.dart';
import '../chat_controller.dart';

/// Saved conversations, newest first. Selecting one opens it.
class ConversationList extends ConsumerWidget {
  const ConversationList({this.onSelected, super.key});

  /// Called after a conversation is opened, for example to close a dialog.
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversations = ref.watch(conversationListProvider);
    final selectedId = ref.watch(
      chatControllerProvider.select((chat) => chat.conversationId),
    );
    final controller = ref.read(chatControllerProvider.notifier);
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    return switch (conversations) {
      AsyncData(:final value) when value.isEmpty => Padding(
        padding: const EdgeInsets.all(12),
        child: Text('Saved conversations appear here.', style: muted),
      ),
      AsyncData(:final value) => ListView.builder(
        itemCount: value.length,
        itemBuilder: (context, index) {
          final conversation = value[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: ListTile(
              selected: conversation.id == selectedId,
              title: Text(
                conversation.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(formatRelativeDate(conversation.updatedAt)),
              trailing: IconButton(
                tooltip: 'Delete conversation',
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline),
                onPressed: () => controller.deleteConversation(conversation.id),
              ),
              onTap: () async {
                await controller.openConversation(conversation.id);
                onSelected?.call();
              },
            ),
          );
        },
      ),
      AsyncError() => Padding(
        padding: const EdgeInsets.all(12),
        child: Text('Conversations could not be loaded.', style: muted),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
