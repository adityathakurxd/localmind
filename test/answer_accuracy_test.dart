import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/knowledge_base/document_normalizer.dart';
import 'package:localmind/features/knowledge_base/knowledge_retriever.dart';
import 'package:localmind/features/knowledge_base/numeric_facts.dart';
import 'package:localmind/features/knowledge_base/rag_prompt.dart';
import 'package:localmind/features/knowledge_base/text_chunker.dart';
import 'package:localmind/services/database/entities.dart';

import 'fixtures/northstar_cases.dart';
import 'fixtures/project_northstar.dart';

void main() {
  final chunks = chunkText(normalizeDocument(projectNorthstarMarkdown));

  group('verifiedCalculations', () {
    for (final testCase in northstarCases) {
      test(testCase.question, () {
        final results = verifiedCalculations(testCase.question, chunks);

        if (testCase.calculation.isEmpty) {
          expect(results, isEmpty);
        }
        for (final expected in testCase.calculation) {
          expect(results.join('\n'), contains(expected));
        }
      });
    }

    test('finds the series from the retrieved table chunk alone', () {
      final table = chunks.firstWhere(
        (c) => c.contains('May 2026: Subscribers'),
      );

      expect(
        verifiedCalculations(
          'Percentage increase in monthly views between April and May?',
          [table],
        ).single,
        'Monthly Views from April 2026 to May 2026: 132,000 → 178,000. '
        'Change: +46,000 (+34.85%).',
      );
    });

    test('never mixes subscribers and views', () {
      final results = verifiedCalculations(
        'Which month had the biggest subscriber growth?',
        chunks,
      ).join();

      expect(results, contains('Subscribers'));
      expect(results, isNot(contains('96,000')));
    });

    test('keeps currency units', () {
      expect(
        verifiedCalculations(
          'Which revenue source has the highest monthly '
          'revenue?',
          chunks,
        ).join(),
        contains('₹60,000'),
      );
    });

    test('formats numbers for people', () {
      expect(formatNumber(13350), '13,350');
      expect(formatNumber(4.2), '4.2');
      expect(formatNumber(1234567.891), '1,234,567.89');
      expect(formatNumber(-2550), '-2,550');
    });
  });

  test('the prompt carries the verified results', () {
    final table = chunks.firstWhere((c) => c.contains('May 2026: Subscribers'));
    final prompt = buildRagPrompt(
      'What was the percentage increase in monthly views between April and '
      'May?',
      Retrieval(RetrievalOutcome.grounded, [
        SearchHit(
          chunk: DocumentChunk(id: '1:2', documentId: 1, index: 2, text: table),
          documentTitle: 'Project Northstar',
          similarity: 0.8,
        ),
      ]),
    );

    expect(prompt, contains('Verified calculations'));
    expect(prompt, contains('+34.85%'));
    expect(prompt, endsWith('between April and May?'));
  });
}
