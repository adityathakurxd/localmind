import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/format_bytes.dart';
import '../../../services/ai/speed_test.dart';
import '../../model_management/model_controller.dart';
import '../../model_management/performance_controller.dart';
import '../onboarding_controller.dart';
import '../onboarding_screen.dart';

class InstallStep extends ConsumerWidget {
  const InstallStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final states = {
      for (final kind in ModelKind.values)
        kind: ref.watch(modelControllerProvider(kind)),
    };
    final onboarding = ref.read(onboardingControllerProvider.notifier);
    final performance = ref.watch(performanceControllerProvider);
    final speed = performance.result;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    final failed = states.values.where((s) => s.status == ModelStatus.error);
    final allReady = states.values.every((s) => s.status == ModelStatus.ready);
    final isWorking = states.values.any((s) => s.isBusy);

    final (String title, String message, List<Widget> actions) =
        allReady &&
            (performance.isRunning || speed == null) &&
            performance.errorMessage == null
        ? (
            'Measuring speed',
            'Both models are running. A short test now measures how fast '
                'Gemma answers on this computer.',
            <Widget>[],
          )
        : allReady && speed?.rating == SpeedRating.slow
        ? (
            'This computer is slow for LocalMind',
            'Gemma generated about ${speed!.tokensPerSecond.toStringAsFixed(1)} '
                'tokens per second here; a comfortable speed is 15 or more. '
                'Answers may take a minute or longer, and other apps may slow '
                'down while LocalMind writes. You can still use it.',
            [
              FilledButton(
                onPressed: () => finishOnboarding(context, ref),
                child: const Text('Continue anyway'),
              ),
            ],
          )
        : allReady
        ? (
            'LocalMind is ready',
            [
              'Both models are installed and running on this computer. From '
                  'now on LocalMind works offline.',
              if (speed != null)
                'Measured speed: ${speed.tokensPerSecond.toStringAsFixed(0)} '
                    'tokens per second on the ${speed.backend.toUpperCase()}.',
            ].join(' '),
            [
              FilledButton(
                onPressed: () => finishOnboarding(context, ref),
                child: const Text('Open LocalMind'),
              ),
            ],
          )
        : failed.isNotEmpty
        ? (
            'Setup did not finish',
            failed.first.errorMessage ?? 'Something went wrong.',
            [
              TextButton(
                onPressed: onboarding.showRequirements,
                child: const Text('Back'),
              ),
              FilledButton(
                onPressed: onboarding.startInstall,
                child: const Text('Retry'),
              ),
            ],
          )
        : isWorking
        ? (
            'Setting up the models',
            'You can keep this window open while the models download. '
                'Interrupted downloads are retried automatically.',
            <Widget>[],
          )
        : (
            'Download paused',
            'The download was cancelled. You can start it again.',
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
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        for (final kind in ModelKind.values)
          _ModelProgressRow(kind: kind, state: states[kind]!),
        if (allReady && performance.isRunning) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 18),
        ],
        const SizedBox(height: 4),
        Text(message, style: muted),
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

class _ModelProgressRow extends ConsumerWidget {
  const _ModelProgressRow({required this.kind, required this.state});

  final ModelKind kind;
  final ModelState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(localModelServiceProvider(kind));
    final total = service.downloadSizeBytes;
    final colorScheme = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colorScheme.onSurfaceVariant);

    final (String status, double? progress) = switch (state.status) {
      ModelStatus.downloading => (
        '${state.downloadProgress}% · '
            '${formatBytes(total * state.downloadProgress ~/ 100)} of '
            '${formatBytes(total)}',
        state.downloadProgress / 100,
      ),
      ModelStatus.loading => ('Loading into memory…', null),
      ModelStatus.checking => ('Checking…', null),
      ModelStatus.ready => ('Ready', 1.0),
      ModelStatus.error => ('Failed', 0.0),
      ModelStatus.installed => ('Installed', 1.0),
      ModelStatus.notInstalled => ('Waiting · ${formatBytes(total)}', 0.0),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  service.displayName,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (state.status == ModelStatus.downloading)
                TextButton(
                  onPressed: ref
                      .read(modelControllerProvider(kind).notifier)
                      .cancelDownload,
                  child: const Text('Cancel'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 6),
          Text(status, style: small),
        ],
      ),
    );
  }
}
