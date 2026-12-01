import 'package:flutter_edge_ai/flutter_edge_ai.dart';

import '../../shared/widgets/status_pill.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/format_bytes.dart';
import '../../core/utils/format_date.dart';
import '../../services/storage/app_preferences.dart';
import 'model_controller.dart';

class ModelStatusCard extends ConsumerWidget {
  const ModelStatusCard({
    required this.kind,
    required this.description,
    super.key,
  });

  final ModelKind kind;
  final String description;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(modelControllerProvider(kind));
    final service = ref.watch(localModelServiceProvider(kind));
    final installedAt = model.isInstalled
        ? ref.watch(appPreferencesProvider).installedModelAt(kind)
        : null;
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
                Icon(
                  kind == ModelKind.chat ? Icons.memory : Icons.hub_outlined,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    service.displayName,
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
              [
                description,
                formatBytes(service.downloadSizeBytes),
                if (installedAt != null) 'Installed ${formatDate(installedAt)}',
              ].join(' · '),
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
            _Actions(kind: kind, state: model),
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
    final tone = switch (state.status) {
      ModelStatus.ready => StatusTone.success,
      ModelStatus.downloading ||
      ModelStatus.loading ||
      ModelStatus.checking => StatusTone.info,
      ModelStatus.error => StatusTone.danger,
      ModelStatus.installed || ModelStatus.notInstalled => StatusTone.neutral,
    };
    return StatusPill(label: label, tone: tone);
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.kind, required this.state});

  final ModelKind kind;
  final ModelState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(modelControllerProvider(kind).notifier);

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
