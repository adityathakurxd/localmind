import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/knowledge_base_config.dart';
import '../../core/errors/error_messages.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_scaffold.dart';
import 'documents_controller.dart';
import 'widgets/add_note_dialog.dart';
import 'widgets/document_tile.dart';

class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsControllerProvider);

    return PageScaffold(
      title: 'Documents',
      subtitle: 'The notes and files that make up your knowledge base.',
      actions: [
        OutlinedButton.icon(
          onPressed: () => _addNote(context, ref),
          icon: const Icon(Icons.edit_note, size: 18),
          label: const Text('Add note'),
        ),
        const SizedBox(width: 12),
        FilledButton.icon(
          onPressed: () => _importFiles(context, ref),
          icon: const Icon(Icons.upload_file, size: 18),
          label: const Text('Import files'),
        ),
      ],
      body: switch (documents) {
        AsyncData(:final value) when value.isEmpty => const EmptyState(
          icon: Icons.description_outlined,
          title: 'No documents yet',
          message:
              'Import text or Markdown files, or add a note. Documents are '
              'split into passages and indexed on this computer.',
        ),
        AsyncData(:final value) => ListView.separated(
          itemCount: value.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, index) => DocumentTile(document: value[index]),
        ),
        AsyncError(:final error) => EmptyState(
          icon: Icons.error_outline,
          title: 'The knowledge base could not be opened',
          message: describeError(error),
          action: OutlinedButton(
            onPressed: () => ref.invalidate(documentsControllerProvider),
            child: const Text('Try again'),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _importFiles(BuildContext context, WidgetRef ref) async {
    final files = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Text and Markdown',
          extensions: KnowledgeBaseConfig.importExtensions,
          uniformTypeIdentifiers: KnowledgeBaseConfig.importTypeIdentifiers,
        ),
      ],
      confirmButtonText: 'Import',
    );
    if (files.isEmpty || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final summary = await ref
          .read(documentsControllerProvider.notifier)
          .importFiles(files);
      messenger.showSnackBar(
        SnackBar(
          content: Text(_describeImport(summary)),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }

  String _describeImport(ImportSummary summary) {
    String files(int count) => count == 1 ? '1 file' : '$count files';
    return [
      if (summary.added.isNotEmpty) 'Imported ${files(summary.added.length)}.',
      if (summary.duplicates.isNotEmpty)
        '${files(summary.duplicates.length)} already in your knowledge base.',
      for (final MapEntry(:key, :value) in summary.failed.entries)
        '$key: $value',
    ].join(' ');
  }

  Future<void> _addNote(BuildContext context, WidgetRef ref) async {
    final note = await showDialog<NoteInput>(
      context: context,
      builder: (_) => const AddNoteDialog(),
    );
    if (note == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await ref
          .read(documentsControllerProvider.notifier)
          .addText(title: note.title, text: note.text);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.isDuplicate
                ? '"${result.document.title}" is already in your knowledge '
                      'base.'
                : '"${result.document.title}" was added.',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }
}
