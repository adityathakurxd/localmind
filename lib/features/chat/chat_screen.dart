import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_scaffold.dart';
import '../model_management/model_controller.dart';
import 'chat_controller.dart';
import 'widgets/chat_composer.dart';
import 'widgets/message_list.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modelStatus = ref.watch(
      modelControllerProvider(ModelKind.chat).select((model) => model.status),
    );
    final chat = ref.watch(chatControllerProvider);
    final controller = ref.read(chatControllerProvider.notifier);

    return PageScaffold(
      title: 'Chat',
      subtitle: 'Ask anything. Answers use your documents when they help.',
      actions: [
        if (chat.messages.isNotEmpty)
          OutlinedButton.icon(
            onPressed: controller.newChat,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New chat'),
          ),
      ],
      body: modelStatus == ModelStatus.ready
          ? Column(
              children: [
                Expanded(
                  child: chat.messages.isEmpty
                      ? const EmptyState(
                          icon: Icons.chat_bubble_outline,
                          title: 'How can I help?',
                          message:
                              'Ask anything. Answers use your documents when '
                              'they are relevant, with sources. Everything runs '
                              'on this computer.',
                        )
                      : MessageList(
                          messages: chat.messages,
                          isGenerating: chat.isGenerating,
                        ),
                ),
                const SizedBox(height: 16),
                ChatComposer(
                  isGenerating: chat.isGenerating,
                  onSend: controller.send,
                  onStop: controller.stop,
                ),
              ],
            )
          : _ModelNotReady(status: modelStatus),
    );
  }
}

class _ModelNotReady extends ConsumerWidget {
  const _ModelNotReady({required this.status});

  final ModelStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isInstalled = status == ModelStatus.installed;
    return EmptyState(
      icon: Icons.memory_outlined,
      title: isInstalled ? 'Model not loaded' : 'Model not ready',
      message: isInstalled
          ? 'Load the model to start chatting.'
          : 'Install the on-device model to start chatting.',
      action: isInstalled
          ? FilledButton(
              onPressed: ref
                  .read(modelControllerProvider(ModelKind.chat).notifier)
                  .load,
              child: const Text('Load model'),
            )
          : FilledButton(
              onPressed: () => context.go(AppRoutes.model),
              child: const Text('Go to model settings'),
            ),
    );
  }
}
