import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_scaffold.dart';

class ModelScreen extends StatelessWidget {
  const ModelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Model',
      subtitle: 'Manage the on-device language model.',
      body: EmptyState(
        icon: Icons.memory_outlined,
        title: 'No model installed',
        message:
            'LocalMind runs Gemma entirely on your computer. Model '
            'installation and status will appear here.',
      ),
    );
  }
}
