import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/ai_config.dart';
import '../../core/utils/format_bytes.dart';
import 'model_controller.dart';

class ModelStatusCard extends ConsumerWidget {
  const ModelStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(modelControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.memory, color: colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AiConfig.chatModelName,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _StatusChip(state: model),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Instruction-tuned · LiteRT-LM · '
              '${formatBytes(AiConfig.chatModelSizeBytes)} download',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (model.status == ModelStatus.downloading) ...[
              const SizedBox(height: 20),
              LinearProgressIndicator(value: model.downloadProgress / 100),
              const SizedBox(height: 8),
              Text(
                'Downloading… ${model.downloadProgress}%',
                style: textTheme.bodySmall,
              ),
            ],
            if (model.status == ModelStatus.loading) ...[
              const SizedBox(height: 20),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text('Loading model into memory…', style: textTheme.bodySmall),
            ],
            if (model.errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                model.errorMessage!,
                style: textTheme.bodyMedium?.copyWith(color: colorScheme.error),
              ),
            ],
            const SizedBox(height: 20),
            _Actions(state: model),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.state});

  final ModelState state;

  @override
  Widget build(BuildContext context) {
    final label = switch (state.status) {
      ModelStatus.checking => 'Checking',
      ModelStatus.notInstalled => 'Not installed',
      ModelStatus.downloading => 'Downloading',
      ModelStatus.installed => 'Installed',
      ModelStatus.loading => 'Loading',
      ModelStatus.ready => switch (state.backend) {
        PreferredBackend.gpu => 'Ready · GPU',
        PreferredBackend.cpu => 'Ready · CPU',
        _ => 'Ready',
      },
      ModelStatus.error => 'Error',
    };
    return Chip(label: Text(label), visualDensity: VisualDensity.compact);
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.state});

  final ModelState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(modelControllerProvider.notifier);

    final buttons = switch (state.status) {
      ModelStatus.checking || ModelStatus.loading => <Widget>[],
      ModelStatus.notInstalled => [
        FilledButton.icon(
          onPressed: controller.install,
          icon: const Icon(Icons.download),
          label: const Text('Download model'),
        ),
      ],
      ModelStatus.downloading => [
        OutlinedButton(
          onPressed: controller.cancelDownload,
          child: const Text('Cancel'),
        ),
      ],
      ModelStatus.installed => [
        FilledButton(onPressed: controller.load, child: const Text('Load')),
        OutlinedButton(
          onPressed: controller.uninstall,
          child: const Text('Remove'),
        ),
      ],
      ModelStatus.ready => [
        OutlinedButton(
          onPressed: controller.unload,
          child: const Text('Unload'),
        ),
        OutlinedButton(
          onPressed: controller.uninstall,
          child: const Text('Remove'),
        ),
      ],
      ModelStatus.error => [
        FilledButton(onPressed: controller.retry, child: const Text('Retry')),
      ],
    };

    return Wrap(spacing: 12, runSpacing: 12, children: buttons);
  }
}
