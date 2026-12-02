import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/format_bytes.dart';
import '../../core/utils/format_date.dart';
import '../../services/ai/inference_service.dart';
import '../../services/ai/speed_test.dart';
import '../../services/device/device_info_service.dart';
import '../../shared/widgets/status_pill.dart';
import '../chat/chat_controller.dart';
import '../knowledge_base/numeric_facts.dart' show formatNumber;
import 'model_controller.dart';
import 'performance_controller.dart';

/// Memory LocalMind holds right now, as the OS counts it.
final appMemoryProvider = FutureProvider.autoDispose<int?>(
  (ref) => ref.watch(deviceInfoServiceProvider).appMemoryBytes(),
);

class PerformanceCard extends ConsumerWidget {
  const PerformanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final performance = ref.watch(performanceControllerProvider);
    final lastAnswer = ref.watch(
      chatControllerProvider.select((chat) => chat.lastAnswer),
    );
    final memory = ref.watch(appMemoryProvider).value;
    final totalMemory = ref.watch(deviceReportProvider).value?.totalMemoryBytes;
    final contextWindow = ref.watch(contextWindowProvider);
    final chatReady =
        ref.watch(
          modelControllerProvider(ModelKind.chat).select((m) => m.status),
        ) ==
        ModelStatus.ready;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final speed = performance.result;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Row(
              label: 'Speed test',
              value: speed == null
                  ? 'Not measured yet'
                  : '${speed.tokensPerSecond.toStringAsFixed(1)} tokens/s on '
                        'the ${speed.backend.toUpperCase()} · first token in '
                        '${speed.timeToFirstToken.inMilliseconds} ms'
                        '${_cpu(speed.cpuPercent)}',
              trailing: speed == null ? null : _RatingPill(speed.rating),
            ),
            if (speed != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Measured ${formatRelativeDate(speed.measuredAt)}',
                  style: muted,
                ),
              ),
            _Row(
              label: 'Last answer',
              value: lastAnswer == null
                  ? 'No answer yet in this session'
                  : _describeAnswer(lastAnswer),
            ),
            _Row(
              label: 'Memory in use',
              value: memory == null ? 'Unknown' : formatMemory(memory),
              trailing: IconButton(
                tooltip: 'Refresh',
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(appMemoryProvider),
              ),
            ),
            _Row(
              label: 'Context window',
              value:
                  '${formatNumber(contextWindow.toDouble())} tokens per conversation'
                  '${totalMemory == null ? '' : ' (${formatMemory(totalMemory)} of memory)'}',
            ),
            const SizedBox(height: 8),
            Text(
              'CPU 100% means one core fully busy; this computer has '
              '${Platform.numberOfProcessors} cores.',
              style: muted,
            ),
            if (performance.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                performance.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: chatReady && !performance.isRunning
                  ? ref
                        .read(performanceControllerProvider.notifier)
                        .runSpeedTest
                  : null,
              icon: performance.isRunning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.speed, size: 18),
              label: Text(
                performance.isRunning ? 'Measuring…' : 'Run speed test',
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Very short answers are too quick to time meaningfully.
  static String _describeAnswer(AnswerStats answer) {
    final measurable =
        answer.tokens >= 10 &&
        answer.duration >= const Duration(milliseconds: 250);
    if (!measurable) return '${answer.tokens} tokens';
    final rate = answer.tokensPerSecond;
    return '${answer.tokens} tokens at '
        '${rate.toStringAsFixed(rate >= 10 ? 0 : 1)} tokens/s'
        '${_cpu(answer.cpuPercent)}';
  }

  static String _cpu(double? percent) =>
      percent == null ? '' : ' · CPU ${percent.round()}%';
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.trailing});

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(child: Text(value)),
        ?trailing,
      ],
    ),
  );
}

class _RatingPill extends StatelessWidget {
  const _RatingPill(this.rating);

  final SpeedRating rating;

  @override
  Widget build(BuildContext context) => switch (rating) {
    SpeedRating.fast => const StatusPill(
      label: 'Fast',
      tone: StatusTone.success,
    ),
    SpeedRating.usable => const StatusPill(
      label: 'Usable',
      tone: StatusTone.info,
    ),
    SpeedRating.slow => const StatusPill(
      label: 'Slow',
      tone: StatusTone.warning,
    ),
  };
}
