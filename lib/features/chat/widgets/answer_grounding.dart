import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/status_pill.dart';
import '../../knowledge_base/knowledge_retriever.dart';
import '../chat_controller.dart';
import 'source_chips.dart';

/// Shows under a reply where its information came from.
class AnswerGrounding extends StatelessWidget {
  const AnswerGrounding({required this.message, super.key});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final retrieval = message.retrieval;
    final small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    if (retrieval == null) {
      return Text('Searching your documents…', style: small);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (retrieval.outcome == RetrievalOutcome.grounded) ...[
          SourceChips(hits: retrieval.hits),
          const SizedBox(height: 8),
          const StatusPill(
            label: 'From your documents',
            tone: StatusTone.info,
            icon: Icons.fact_check_outlined,
          ),
          const SizedBox(height: 6),
          _Note(
            icon: Icons.info_outline,
            text:
                'Based on passages from your documents. The model can still '
                'make mistakes, so check the sources.',
            style: small,
          ),
        ] else if (retrieval.outcome == RetrievalOutcome.emptyKnowledgeBase)
          const StatusPill(
            label: 'General knowledge',
            tone: StatusTone.neutral,
            icon: Icons.public,
          )
        else ...[
          const StatusPill(
            label: 'General knowledge',
            tone: StatusTone.warning,
            icon: Icons.public,
          ),
          const SizedBox(height: 6),
          _Note(
            icon: Icons.info_outline,
            text: retrieval.outcome == RetrievalOutcome.noMatches
                ? 'Nothing in your documents matched this question, so the '
                      "answer comes from the model's general knowledge."
                : 'Your documents could not be searched (is the embedding '
                      'model installed?), so the answer comes from the '
                      "model's general knowledge.",
            style: small,
          ),
        ],
        if (message.historyWasReset) ...[
          const SizedBox(height: 6),
          _Note(
            icon: Icons.history_toggle_off,
            text:
                'The conversation got too long, so earlier messages were '
                "cleared from the model's memory.",
            style: small,
          ),
        ],
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.style});

  final IconData icon;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: style?.color),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}
