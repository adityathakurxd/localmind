import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_scaffold.dart';
import '../documents/documents_controller.dart';
import '../model_management/model_controller.dart';
import 'chat_controller.dart';
import 'widgets/chat_composer.dart';
import 'widgets/context_meter.dart';
import 'widgets/conversation_list.dart';
import 'widgets/message_list.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showPanel =
        MediaQuery.sizeOf(context).width >=
        AppConstants.conversationPanelBreakpoint;
    final hasMessages = ref.watch(
      chatControllerProvider.select((chat) => chat.messages.isNotEmpty),
    );
    final controller = ref.read(chatControllerProvider.notifier);

    final page = PageScaffold(
      title: 'Chat',
      subtitle: 'Ask anything. Answers use your documents when they help.',
      actions: [
        if (!showPanel)
          IconButton(
            tooltip: 'Conversations',
            icon: const Icon(Icons.history),
            onPressed: () => _showConversations(context),
          ),
        if (hasMessages && !showPanel) ...[
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: controller.newChat,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New chat'),
          ),
        ],
      ],
      body: const _ChatBody(),
    );

    if (!showPanel) return page;
    return Row(
      children: [
        Container(
          width: AppConstants.conversationPanelWidth,
          decoration: const BoxDecoration(
            border: Border(right: BorderSide(color: AppColors.border)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 28, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Conversations',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: controller.newChat,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New chat'),
              ),
              const SizedBox(height: 12),
              const Expanded(child: ConversationList()),
            ],
          ),
        ),
        Expanded(child: page),
      ],
    );
  }

  void _showConversations(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Conversations'),
        content: SizedBox(
          width: 420,
          height: 420,
          child: ConversationList(
            onSelected: () => Navigator.of(dialogContext).pop(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _ChatBody extends ConsumerWidget {
  const _ChatBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modelStatus = ref.watch(
      modelControllerProvider(ModelKind.chat).select((model) => model.status),
    );
    final chat = ref.watch(chatControllerProvider);
    final controller = ref.read(chatControllerProvider.notifier);

    if (modelStatus != ModelStatus.ready && chat.messages.isEmpty) {
      return _ModelNotReady(status: modelStatus);
    }

    return Column(
      children: [
        Expanded(
          child: chat.messages.isEmpty
              ? _Welcome(onAsk: controller.send)
              : MessageList(
                  messages: chat.messages,
                  isGenerating: chat.isGenerating,
                ),
        ),
        const SizedBox(height: 16),
        if (modelStatus == ModelStatus.ready) ...[
          const ContextMeter(),
          ChatComposer(
            isGenerating: chat.isGenerating,
            onSend: controller.send,
            onStop: controller.stop,
          ),
        ] else
          _ModelNotReadyBanner(status: modelStatus),
      ],
    );
  }
}

class _Welcome extends ConsumerWidget {
  const _Welcome({required this.onAsk});

  final ValueChanged<String> onAsk;

  static const _documentSuggestions = [
    'Summarise my notes in five bullet points',
    'What dates and deadlines are in my documents?',
    'What decisions are recorded in my notes?',
  ];

  static const _generalSuggestions = [
    'Plan a 3-day trip to Lisbon',
    'Explain how on-device AI works',
    'Draft a polite follow-up email',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsControllerProvider).value ?? const [];
    final hasDocuments = documents.isNotEmpty;
    final suggestions = hasDocuments
        ? _documentSuggestions
        : _generalSuggestions;

    return EmptyState(
      icon: Icons.auto_awesome_outlined,
      title: 'How can I help?',
      message: hasDocuments
          ? 'Ask anything. Answers draw on your ${documents.length} '
                '${documents.length == 1 ? 'document' : 'documents'} when '
                'they are relevant, with sources. Everything runs on this '
                'computer.'
          : 'Ask anything. Everything runs on this computer. Add documents '
                'to get answers grounded in your own notes, with sources.',
      action: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final suggestion in suggestions)
                ActionChip(
                  label: Text(suggestion),
                  onPressed: () => onAsk(suggestion),
                ),
            ],
          ),
          if (!hasDocuments) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => context.go(AppRoutes.documents),
              icon: const Icon(Icons.upload_file, size: 18),
              label: const Text('Add documents'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModelNotReady extends ConsumerWidget {
  const _ModelNotReady({required this.status});

  final ModelStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (status == ModelStatus.loading || status == ModelStatus.checking) {
      return const EmptyState(
        icon: Icons.memory_outlined,
        title: 'Loading the model',
        message: 'Gemma is being loaded into memory. This takes a moment.',
        action: SizedBox(width: 160, child: LinearProgressIndicator()),
      );
    }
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
              onPressed: () => context.go(AppRoutes.settings),
              child: const Text('Go to model settings'),
            ),
    );
  }
}

/// Shown instead of the composer while reading a saved conversation without
/// a loaded model.
class _ModelNotReadyBanner extends ConsumerWidget {
  const _ModelNotReadyBanner({required this.status});

  final ModelStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        const Expanded(child: Text('Load the model to continue this chat.')),
        if (status == ModelStatus.installed)
          FilledButton(
            onPressed: ref
                .read(modelControllerProvider(ModelKind.chat).notifier)
                .load,
            child: const Text('Load model'),
          ),
      ],
    );
  }
}
