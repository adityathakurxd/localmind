import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/page_scaffold.dart';
import 'model_status_card.dart';

class ModelScreen extends StatelessWidget {
  const ModelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      title: 'Model',
      subtitle: 'Manage the on-device language model.',
      body: SingleChildScrollView(child: ModelStatusCard()),
    );
  }
}
