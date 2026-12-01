import '../../core/constants/knowledge_base_config.dart';

/// Splits [text] into passages of at most [maxChars] characters.
///
/// Every line of the text is kept as its own line, so lists and table rows
/// (see `normalizeDocument`) stay intact. Lines that are too long are split
/// into sentences, then words. Consecutive pieces are packed together up to
/// [maxChars], and each chunk starts with up to [overlapChars] of the previous
/// chunk's last pieces.
///
/// Markdown headings (`#`, `##`, …) start a new chunk, so one passage never
/// mixes two sections, and a section that needs several chunks repeats its
/// heading at the start of each, so every passage keeps its context.
List<String> chunkText(
  String text, {
  int maxChars = KnowledgeBaseConfig.chunkMaxChars,
  int overlapChars = KnowledgeBaseConfig.chunkOverlapChars,
}) {
  assert(overlapChars < maxChars, 'overlap must be smaller than a chunk');

  final pieces = [
    for (final line in _lines(text))
      for (final (index, part) in _fit(line, maxChars).indexed)
        (text: part, startsLine: index == 0),
  ];

  final chunks = <String>[];
  var current = <_Piece>[];
  _Piece? heading;

  bool hasContent(List<_Piece> parts) => parts.any((p) => !_isHeading(p));

  for (final piece in pieces) {
    if (_isHeading(piece)) {
      if (hasContent(current)) {
        chunks.add(_join(current));
        current = [];
      }
      heading = piece;
      current.add(piece);
      continue;
    }
    if (current.isNotEmpty && _join([...current, piece]).length > maxChars) {
      chunks.add(_join(current));
      final prefix = [?heading];
      final room = maxChars - piece.text.length - _join(prefix).length - 2;
      current = [
        ...prefix,
        ..._overlap(current, overlapChars, room).where((p) => p != heading),
      ];
    }
    current.add(piece);
  }
  if (hasContent(current)) chunks.add(_join(current));
  return chunks;
}

bool _isHeading(_Piece piece) => piece.startsLine && piece.text.startsWith('#');

typedef _Piece = ({String text, bool startsLine});

/// Pieces that start a line of the original text start a new line.
String _join(List<_Piece> pieces) {
  final buffer = StringBuffer();
  for (final (index, piece) in pieces.indexed) {
    if (index > 0) buffer.write(piece.startsLine ? '\n' : ' ');
    buffer.write(piece.text);
  }
  return buffer.toString();
}

Iterable<String> _lines(String text) => text
    .replaceAll('\r\n', '\n')
    .split('\n')
    .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
    .where((line) => line.isNotEmpty);

/// Breaks a line into pieces that are each at most [maxChars] long.
List<String> _fit(String line, int maxChars) {
  if (line.length <= maxChars) return [line];
  final sentences = line.split(RegExp(r'(?<=[.!?])\s+'));
  return [
    for (final sentence in sentences)
      if (sentence.length <= maxChars)
        sentence
      else
        ..._splitWords(sentence, maxChars),
  ];
}

List<String> _splitWords(String sentence, int maxChars) {
  final parts = <String>[];
  var buffer = StringBuffer();
  for (final word in sentence.split(' ')) {
    if (word.length > maxChars) {
      if (buffer.isNotEmpty) parts.add(buffer.toString());
      buffer = StringBuffer();
      for (var i = 0; i < word.length; i += maxChars) {
        final end = i + maxChars < word.length ? i + maxChars : word.length;
        parts.add(word.substring(i, end));
      }
      continue;
    }
    final separator = buffer.isEmpty ? '' : ' ';
    if (buffer.length + separator.length + word.length > maxChars) {
      parts.add(buffer.toString());
      buffer = StringBuffer(word);
    } else {
      buffer.write('$separator$word');
    }
  }
  if (buffer.isNotEmpty) parts.add(buffer.toString());
  return parts;
}

/// The trailing pieces of [previous] that fit in both the overlap budget and
/// the room left next to the next piece.
List<_Piece> _overlap(List<_Piece> previous, int overlapChars, int room) {
  final budget = overlapChars < room ? overlapChars : room;
  final carried = <_Piece>[];
  for (final piece in previous.reversed) {
    if (_join([piece, ...carried]).length > budget) break;
    carried.insert(0, piece);
  }
  return carried;
}
