import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../services/database/entities.dart';

/// One document an answer drew on, with the citation numbers of its passages.
class SourceGroup {
  const SourceGroup({required this.title, required this.passages});

  final String title;

  /// Citation number (as used in the answer, starting at 1) and passage.
  final List<(int, SearchHit)> passages;

  String get numbersLabel =>
      formatCitationNumbers([for (final (number, _) in passages) number]);
}

/// Groups retrieved passages by document, keeping retrieval order, so a
/// document that supplied several passages appears once.
List<SourceGroup> groupSources(List<SearchHit> hits) {
  final groups = <int, List<(int, SearchHit)>>{};
  for (final (index, hit) in hits.indexed) {
    groups.putIfAbsent(hit.chunk.documentId, () => []).add((index + 1, hit));
  }
  return [
    for (final passages in groups.values)
      SourceGroup(title: passages.first.$2.documentTitle, passages: passages),
  ];
}

/// "1–4", "1, 3" or "2": consecutive numbers collapse into a range.
String formatCitationNumbers(List<int> numbers) {
  final sorted = [...numbers]..sort();
  final parts = <String>[];
  for (var i = 0; i < sorted.length;) {
    var end = i;
    while (end + 1 < sorted.length && sorted[end + 1] == sorted[end] + 1) {
      end++;
    }
    parts.add(
      end - i >= 2
          ? '${sorted[i]}–${sorted[end]}'
          : [for (var k = i; k <= end; k++) '${sorted[k]}'].join(', '),
    );
    i = end + 1;
  }
  return parts.join(', ');
}

/// One chip per source document; tapping it shows the passages used.
class SourceChips extends StatelessWidget {
  const SourceChips({required this.hits, super.key});

  final List<SearchHit> hits;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final group in groupSources(hits))
          ActionChip(
            avatar: const Icon(Icons.description_outlined, size: 16),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: group.title),
                    TextSpan(
                      text: '  [${group.numbersLabel}]',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            tooltip: group.passages.length == 1
                ? 'Show the passage'
                : 'Show the ${group.passages.length} passages',
            visualDensity: VisualDensity.compact,
            onPressed: () => _showPassages(context, group),
          ),
      ],
    );
  }

  void _showPassages(BuildContext context, SourceGroup group) {
    final small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(group.title),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (number, hit) in group.passages) ...[
                  Text(
                    '[$number] · Passage ${hit.chunk.index + 1} · '
                    '${(hit.similarity * 100).round()}% match',
                    style: small?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: SelectableText(hit.chunk.text),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
