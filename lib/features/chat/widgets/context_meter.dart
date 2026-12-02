import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/ai_config.dart';
import '../../../services/ai/inference_service.dart';
import '../../knowledge_base/numeric_facts.dart' show formatNumber;
import '../chat_controller.dart';

/// How much of the model's context window this conversation uses.
class ContextMeter extends ConsumerWidget {
  const ContextMeter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final used = ref.watch(
      chatControllerProvider.select((chat) => chat.contextTokens),
    );
    if (used == 0) return const SizedBox.shrink();

    final limit = ref.watch(contextWindowProvider);
    final fraction = (used / limit).clamp(0.0, 1.0);
    final nearlyFull = fraction >= AiConfig.contextWarningFraction;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: nearlyFull
          ? AppColors.onYellow
          : Theme.of(context).colorScheme.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 3,
                    color: nearlyFull ? AppColors.onYellow : null,
                    backgroundColor: nearlyFull ? AppColors.yellow : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message:
                    'The model remembers this conversation within a limited '
                    'window of tokens: instructions, your questions with their '
                    'document excerpts, and its answers.',
                child: Text(
                  'Context ${formatNumber(used.toDouble())} / '
                  '${formatNumber(limit.toDouble())} tokens',
                  style: small,
                ),
              ),
            ],
          ),
          if (nearlyFull)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'This conversation is nearly full. A question that does not fit '
                'starts a fresh model memory; use New chat for a new topic.',
                style: small,
              ),
            ),
        ],
      ),
    );
  }
}
