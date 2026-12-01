import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_scaffold.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Chat',
      subtitle: 'Ask questions about your knowledge base.',
      body: EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'No conversations yet',
        message:
            'Chat with an on-device Gemma model. Your questions and '
            'answers never leave this computer.',
      ),
    );
  }
}
