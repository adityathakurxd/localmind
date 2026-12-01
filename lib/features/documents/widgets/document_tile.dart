import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../services/database/entities.dart';
import '../documents_controller.dart';

class DocumentTile extends ConsumerWidget {
  const DocumentTile({required this.document, super.key});

  final KnowledgeDocument document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(
      indexingProgressProvider.select((map) => map[document.id]),
    );
    final colorScheme = Theme.of(context).colorScheme;
    final controller = ref.read(documentsControllerProvider.notifier);

    final status = switch (document.status) {
      _ when progress != null => 'Indexing… ${(progress * 100).round()}%',
      IndexingStatus.pending => 'Waiting to be indexed',
      IndexingStatus.indexing => 'Indexing…',
      IndexingStatus.indexed =>
        '${document.chunkCount} passages · ${formatBytes(document.sizeBytes)}',
      IndexingStatus.failed =>
        'Indexing failed: ${document.errorMessage ?? 'unknown error'}',
    };

    return ListTile(
      leading: Icon(
        document.status == IndexingStatus.failed
            ? Icons.error_outline
            : Icons.description_outlined,
        color: document.status == IndexingStatus.failed
            ? colorScheme.error
            : null,
      ),
      title: Text(document.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(status),
          if (progress != null) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(value: progress),
          ],
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (document.status == IndexingStatus.failed && progress == null)
            IconButton(
              tooltip: 'Retry indexing',
              icon: const Icon(Icons.refresh),
              onPressed: () =>
                  _run(context, () => controller.retry(document.id)),
            ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: progress != null
                ? null
                : () => _confirmDelete(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text(
          '"${document.title}" and its indexed passages will be removed from '
          'your knowledge base.',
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
    if (confirmed != true || !context.mounted) return;
    await _run(
      context,
      () => ref.read(documentsControllerProvider.notifier).delete(document.id),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }
}
