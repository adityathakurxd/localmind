import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_scaffold.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Documents',
      subtitle: 'The notes and files that make up your knowledge base.',
      body: EmptyState(
        icon: Icons.description_outlined,
        title: 'No documents yet',
        message:
            'Imported documents are indexed locally so LocalMind can '
            'answer questions about them.',
      ),
    );
  }
}
