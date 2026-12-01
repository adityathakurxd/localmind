import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/page_scaffold.dart';
import 'model_controller.dart';
import 'model_status_card.dart';

class ModelScreen extends StatelessWidget {
  const ModelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Models',
      subtitle: 'The on-device models that power LocalMind.',
      body: SingleChildScrollView(
        child: Column(
          children: [
            ModelStatusCard(
              kind: ModelKind.chat,
              description: 'Answers questions · LiteRT-LM',
            ),
            SizedBox(height: 16),
            ModelStatusCard(
              kind: ModelKind.embedding,
              description: 'Indexes and searches documents · LiteRT-LM',
            ),
          ],
        ),
      ),
    );
  }
}
