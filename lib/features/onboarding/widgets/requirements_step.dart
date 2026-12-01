import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/status_pill.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/ai_config.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../services/device/device_info_service.dart';
import '../../model_management/model_controller.dart';
import '../device_requirements.dart';
import '../onboarding_controller.dart';
import '../onboarding_screen.dart';

class RequirementsStep extends ConsumerWidget {
  const RequirementsStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final report = ref.watch(deviceReportProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Check your device',
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'LocalMind runs a language model on your computer. Here is what it '
          'needs and how your device compares.',
          style: textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        const _ModelSummary(),
        const SizedBox(height: 20),
        switch (report) {
          AsyncData(:final value) => _Checks(
            result: evaluateRequirements(
              value,
              modelSizeBytes: AiConfig.totalDownloadBytes,
            ),
          ),
          AsyncError() => _CheckFailed(
            onRetry: () => ref.invalidate(deviceReportProvider),
          ),
          _ => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ],
    );
  }
}

class _ModelSummary extends StatelessWidget {
  const _ModelSummary();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${AiConfig.chatModelName} + ${AiConfig.embeddingModelName}',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'A language model that answers, and a small embedding model that '
            'indexes your documents.\n'
            '${formatBytes(AiConfig.totalDownloadBytes)} one-time download '
            'from Hugging Face · Apache 2.0 licence\n'
            'Recommended: 8 GB of memory · Uses the GPU when available',
            style: muted,
          ),
        ],
      ),
    );
  }
}

class _Checks extends ConsumerWidget {
  const _Checks({required this.result});

  final RequirementsResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isInstalled = ModelKind.values.every(
      (kind) => ref.watch(
        modelControllerProvider(kind).select((model) => model.isInstalled),
      ),
    );
    final onboarding = ref.read(onboardingControllerProvider.notifier);

    final primaryLabel = isInstalled
        ? 'Continue'
        : result.hasWarnings
        ? 'Download anyway'
        : 'Download models';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final check in result.checks) _CheckRow(check: check),
        if (!result.canInstall)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'The model cannot be installed on this device. You can still '
              'explore the app.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 12,
          runSpacing: 12,
          children: [
            TextButton(onPressed: onboarding.back, child: const Text('Back')),
            OutlinedButton(
              onPressed: () => finishOnboarding(context, ref),
              child: const Text('Set up later'),
            ),
            FilledButton(
              onPressed: result.canInstall || isInstalled
                  ? onboarding.startInstall
                  : null,
              child: Text(primaryLabel),
            ),
          ],
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check});

  final RequirementCheck check;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (icon, tone) = switch (check.level) {
      CheckLevel.pass => (Icons.check, StatusTone.success),
      CheckLevel.warning => (Icons.priority_high, StatusTone.warning),
      CheckLevel.fail => (Icons.close, StatusTone.danger),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ToneIcon(icon: icon, tone: tone, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  check.title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  check.message,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckFailed extends StatelessWidget {
  const _CheckFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('The device check did not complete.'),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onRetry, child: const Text('Check again')),
      ],
    );
  }
}
