import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/knowledge_base/text_chunker.dart';

void main() {
  test('short text is one chunk, lines kept, spaces normalised', () {
    expect(chunkText('  Hello   there\n   world.  '), ['Hello there\nworld.']);
  });

  test('empty text has no chunks', () {
    expect(chunkText(' \n\n '), isEmpty);
  });

  test('small paragraphs are packed together', () {
    final chunks = chunkText(
      'First paragraph.\n\nSecond paragraph.\n\nThird paragraph.',
      maxChars: 40,
      overlapChars: 0,
    );

    expect(chunks, ['First paragraph.\nSecond paragraph.', 'Third paragraph.']);
  });

  test('no chunk exceeds the limit', () {
    final text = List.generate(
      60,
      (i) => 'Sentence number $i talks about topic ${i % 7}.',
    ).join(' ');

    final chunks = chunkText(text, maxChars: 200, overlapChars: 50);

    expect(chunks.length, greaterThan(5));
    expect(chunks.every((c) => c.length <= 200), isTrue);
  });

  test('long paragraphs split at sentence boundaries', () {
    final chunks = chunkText(
      'Alpha beta gamma. Delta epsilon zeta. Eta theta iota.',
      maxChars: 20,
      overlapChars: 0,
    );

    expect(chunks, [
      'Alpha beta gamma.',
      'Delta epsilon zeta.',
      'Eta theta iota.',
    ]);
  });

  test('consecutive chunks overlap', () {
    final chunks = chunkText(
      'One one one. Two two two. Three three. Four four four.',
      maxChars: 30,
      overlapChars: 15,
    );

    for (var i = 1; i < chunks.length; i++) {
      final previousEnd = chunks[i - 1].split('. ').last;
      expect(chunks[i], startsWith(previousEnd));
    }
  });

  test('a single very long word is still split', () {
    final chunks = chunkText('x' * 50, maxChars: 20, overlapChars: 0);

    expect(chunks.map((c) => c.length), [20, 20, 10]);
  });

  test('table rows stay on their own lines', () {
    final chunks = chunkText(
      'Growth, May: Subscribers 18,900.\nGrowth, June: Subscribers 21,750.',
    );

    expect(chunks.single.split('\n'), hasLength(2));
  });

  test('a heading starts a new chunk', () {
    final chunks = chunkText(
      '## Pricing\nThe course costs 2,499.\n## Risks\nBurnout is a risk.',
    );

    expect(chunks, [
      '## Pricing\nThe course costs 2,499.',
      '## Risks\nBurnout is a risk.',
    ]);
  });

  test('a long section repeats its heading in every chunk', () {
    final text = [
      '## Experiments',
      for (var i = 0; i < 12; i++) 'Finding number $i was recorded in detail.',
    ].join('\n');

    final chunks = chunkText(text, maxChars: 200, overlapChars: 40);

    expect(chunks.length, greaterThan(2));
    expect(chunks.every((c) => c.startsWith('## Experiments\n')), isTrue);
    expect(chunks.every((c) => c.length <= 200), isTrue);
  });

  test('consecutive headings stay with the text that follows', () {
    expect(chunkText('# Report\n## Growth\nViews grew.'), [
      '# Report\n## Growth\nViews grew.',
    ]);
  });

  test('all text is kept', () {
    const text =
        'Lorem ipsum dolor sit amet. Consectetur adipiscing elit. '
        'Sed do eiusmod tempor. Incididunt ut labore et dolore.';

    final chunks = chunkText(text, maxChars: 40, overlapChars: 0);

    expect(chunks.join(' '), text);
  });
}
