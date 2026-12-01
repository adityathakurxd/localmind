import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/chat/widgets/source_chips.dart';
import 'package:localmind/services/database/entities.dart';
import 'package:material_ui/material_ui.dart';

SearchHit passage(int documentId, String title, int index) => SearchHit(
  chunk: DocumentChunk(
    id: '$documentId:$index',
    documentId: documentId,
    index: index,
    text: 'Passage $index of $title',
  ),
  documentTitle: title,
  similarity: 0.8,
);

void main() {
  test('passages from one document form one group', () {
    final groups = groupSources([
      passage(1, 'Strategy', 0),
      passage(1, 'Strategy', 3),
      passage(2, 'Budget', 1),
      passage(1, 'Strategy', 5),
    ]);

    expect(groups.map((g) => g.title), ['Strategy', 'Budget']);
    expect(groups.first.passages.map((p) => p.$1), [1, 2, 4]);
    expect(groups.first.numbersLabel, '1, 2, 4');
    expect(groups.last.numbersLabel, '3');
  });

  test('consecutive citation numbers collapse into a range', () {
    expect(formatCitationNumbers([1, 2, 3, 4]), '1–4');
    expect(formatCitationNumbers([4, 1, 2]), '1, 2, 4');
    expect(formatCitationNumbers([1, 2, 3, 5]), '1–3, 5');
    expect(formatCitationNumbers([2]), '2');
  });

  testWidgets('shows one chip per document and all its passages', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SourceChips(
            hits: [for (var i = 0; i < 4; i++) passage(1, 'Strategy', i)],
          ),
        ),
      ),
    );

    expect(find.byType(ActionChip), findsOneWidget);
    expect(find.textContaining('[1–4]'), findsOneWidget);

    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      expect(find.text('Passage $i of Strategy'), findsOneWidget);
    }
  });
}
