import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
        FilledButton.icon(
          onPressed: () => _addNote(context, ref),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add note'),
        ),
      ],
      body: switch (documents) {
        AsyncData(:final value) when value.isEmpty => const EmptyState(
          icon: Icons.description_outlined,
          title: 'No documents yet',
          message:
              'Add notes to build your knowledge base. They are split into '
              'passages and indexed on this computer.',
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
