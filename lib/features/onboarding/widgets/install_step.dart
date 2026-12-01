import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/ai_config.dart';
import '../../../core/utils/format_bytes.dart';
import '../../model_management/model_controller.dart';
import '../onboarding_controller.dart';
import '../onboarding_screen.dart';

class InstallStep extends ConsumerWidget {
  const InstallStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(modelControllerProvider);
    final controller = ref.read(modelControllerProvider.notifier);
    final onboarding = ref.read(onboardingControllerProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    final (title, body, actions) = switch (model.status) {
      ModelStatus.downloading => (
        'Downloading ${AiConfig.chatModelName}',
        _DownloadProgress(percent: model.downloadProgress),
        [
          OutlinedButton(
            onPressed: controller.cancelDownload,
            child: const Text('Cancel'),
          ),
        ],
      ),
      ModelStatus.loading || ModelStatus.checking => (
        'Preparing the model',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              'Loading the model into memory. This takes a moment.',
              style: muted,
            ),
          ],
        ),
        <Widget>[],
      ),
      ModelStatus.ready => (
        'LocalMind is ready',
        Text(
          'The model is installed and running on this computer. From now on '
          'LocalMind works offline.',
          style: muted,
        ),
        [
          FilledButton(
            onPressed: () => finishOnboarding(context, ref),
            child: const Text('Open LocalMind'),
          ),
        ],
      ),
      ModelStatus.error => (
        'Setup did not finish',
        Text(model.errorMessage ?? 'Something went wrong.', style: muted),
        [
          TextButton(
            onPressed: onboarding.showRequirements,
            child: const Text('Back'),
          ),
          FilledButton(onPressed: controller.retry, child: const Text('Retry')),
        ],
      ),
      ModelStatus.notInstalled || ModelStatus.installed => (
        'Download paused',
        Text(
          'The download was cancelled. You can start it again.',
          style: muted,
        ),
        [
          TextButton(
            onPressed: onboarding.showRequirements,
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: onboarding.startInstall,
            child: const Text('Download again'),
          ),
        ],
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        body,
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 12,
            children: actions,
          ),
        ],
      ],
    );
  }
}

class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final total = AiConfig.chatModelSizeBytes;
    final downloaded = total * percent ~/ 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(value: percent / 100),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('$percent%'),
            const Spacer(),
            Text('${formatBytes(downloaded)} of ${formatBytes(total)}'),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'You can keep this window open while the model downloads. '
          'Interrupted downloads are retried automatically.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
