import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/database/entities.dart';
import '../../services/database/knowledge_base_database.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_scaffold.dart';

final documentListProvider = FutureProvider<List<KnowledgeDocument>>((
  ref,
) async {
  final database = await ref.watch(knowledgeBaseDatabaseProvider.future);
  return database.listDocuments();
});

class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentListProvider);

    return PageScaffold(
      title: 'Documents',
      subtitle: 'The notes and files that make up your knowledge base.',
      body: switch (documents) {
        AsyncData(:final value) when value.isEmpty => const EmptyState(
          icon: Icons.description_outlined,
          title: 'No documents yet',
          message:
              'Imported documents are indexed locally so LocalMind can '
              'answer questions about them.',
        ),
        AsyncData(:final value) => ListView.separated(
          itemCount: value.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, index) => ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(value[index].title),
            subtitle: Text('${value[index].chunkCount} passages'),
          ),
        ),
        AsyncError(:final error) => EmptyState(
          icon: Icons.error_outline,
          title: 'The knowledge base could not be opened',
          message: '$error',
          action: OutlinedButton(
            onPressed: () => ref.invalidate(knowledgeBaseDatabaseProvider),
            child: const Text('Try again'),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
