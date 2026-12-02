import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/utils/format_bytes.dart';
import '../../services/ai/inference_service.dart';
import '../../services/database/conversation_store.dart';
import '../../shared/widgets/page_scaffold.dart';
import '../chat/chat_controller.dart';
import 'model_controller.dart';
import 'model_status_card.dart';
import 'performance_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Settings',
      subtitle: 'On-device models and the data LocalMind keeps.',
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionTitle('Models'),
            ModelStatusCard(
              kind: ModelKind.chat,
              description: 'Answers questions · LiteRT-LM',
            ),
            SizedBox(height: 16),
            ModelStatusCard(
              kind: ModelKind.embedding,
              description: 'Indexes and searches documents · LiteRT-LM',
            ),
            SizedBox(height: 32),
            _SectionTitle('Performance'),
            PerformanceCard(),
            SizedBox(height: 32),
            _SectionTitle('Storage and data'),
            _StorageCard(),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

class StorageUsage {
  const StorageUsage({
    required this.location,
    required this.modelBytes,
    required this.dataBytes,
  });

  final String location;
  final int modelBytes;

  /// Knowledge base and conversations.
  final int dataBytes;
}

final storageUsageProvider = FutureProvider.autoDispose<StorageUsage>((
  ref,
) async {
  final directory = await getApplicationSupportDirectory();
  var dataBytes = 0;
  await for (final entity in directory.list(recursive: true)) {
    if (entity is File && entity.path.endsWith('.db')) {
      dataBytes += await entity.length();
    }
  }
  return StorageUsage(
    location: directory.path,
    modelBytes: await InferenceService.modelStorageBytes(),
    dataBytes: dataBytes,
  );
});

class _StorageCard extends ConsumerWidget {
  const _StorageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(storageUsageProvider);
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            switch (usage) {
              AsyncData(:final value) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _UsageRow('Models', formatBytes(value.modelBytes)),
                  _UsageRow(
                    'Knowledge base and conversations',
                    formatBytes(value.dataBytes),
                  ),
                  const SizedBox(height: 8),
                  SelectableText('Stored in ${value.location}', style: muted),
                ],
              ),
              AsyncError() => Text(
                'Storage usage could not be read.',
                style: muted,
              ),
              _ => const LinearProgressIndicator(),
            },
            const SizedBox(height: 12),
            Text(
              'Everything stays on this computer. Nothing is uploaded.',
              style: muted,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => _deleteConversations(context, ref),
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: const Text('Delete all conversations'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteConversations(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all conversations?'),
        content: const Text(
          'Saved chats are removed. Your documents and models stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final store = await ref.read(conversationStoreProvider.future);
    await store.deleteAll();
    await ref.read(chatControllerProvider.notifier).newChat();
    ref
      ..invalidate(conversationListProvider)
      ..invalidate(storageUsageProvider);
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
