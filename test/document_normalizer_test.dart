import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/knowledge_base/document_normalizer.dart';
import 'package:localmind/features/knowledge_base/text_chunker.dart';

import 'fixtures/project_northstar.dart';

void main() {
  final chunks = chunkText(normalizeDocument(projectNorthstarMarkdown));

  group('normalizeDocument', () {
    test('turns table rows into self-contained lines', () {
      final text = normalizeDocument(projectNorthstarMarkdown);

      expect(
        text,
        contains(
          'Historical growth, March 2026: Subscribers 12,200; Monthly Views '
          '96,000; Videos Published 10.',
        ),
      );
      expect(text, contains('Traffic sources, YouTube Search: Share 32%.'));
      expect(text, contains('YouTube advertising: Monthly Revenue ₹18,500.'));
      expect(text, isNot(contains('|')));
    });

    test('uses no caption when the line above is a sentence', () {
      const table =
          'The results were:\n| Metric | A |\n|---|---|\n| CTR | 4% |';

      expect(normalizeDocument(table), contains('\nCTR: A 4%.'));
    });

    test('leaves text without tables unchanged', () {
      const text = 'Line one.\n\nA | pipe in prose.';

      expect(normalizeDocument(text), text);
    });
  });

  group('chunks keep values with their meaning', () {
    // A value may appear as a table row or in prose; either way the line
    // that holds it must say what it measures.
    const meanings = {
      '96,000': ['Monthly Views 96,000'],
      '132,000': ['Monthly Views 132,000', 'views increased from 132,000'],
      '15,800': ['Subscribers 15,800'],
      '8,400': ['Subscribers 8,400', '8,400 subscribers'],
      '21,750': ['Subscribers 21,750', '21,750 subscribers'],
      '₹2,499': ['price is ₹2,499'],
    };

    test('every line with a value also names what it measures', () {
      for (final MapEntry(key: value, value: contexts) in meanings.entries) {
        final lines = [
          for (final chunk in chunks)
            ...chunk.split('\n').where((line) => line.contains(value)),
        ];
        expect(lines, isNotEmpty, reason: value);
        for (final line in lines) {
          expect(
            contexts.any(line.contains),
            isTrue,
            reason: '"$value" without its meaning in: $line',
          );
        }
      }
    });

    test('the whole growth table stays in one chunk', () {
      expect(
        chunks.where(
          (c) =>
              c.contains('January 2026: Subscribers') &&
              c.contains('June 2026: Subscribers'),
        ),
        isNotEmpty,
      );
    });
  });
}
