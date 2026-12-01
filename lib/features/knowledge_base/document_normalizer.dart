/// Prepares document text for chunking.
///
/// Markdown tables are rewritten as one self-contained line per row that
/// repeats the table caption and the column names:
///
/// ```text
/// Historical growth
/// | Month      | Subscribers | Monthly Views |
/// |------------|-------------|---------------|
/// | March 2026 | 12,200      | 96,000        |
/// ```
///
/// becomes `Historical growth, March 2026: Subscribers 12,200; Monthly Views
/// 96,000.` A chunk that contains a value then always contains what the value
/// measures, and no model has to count columns.
String normalizeDocument(String text) {
  final lines = text.replaceAll('\r\n', '\n').split('\n');
  final output = <String>[];

  for (var i = 0; i < lines.length; i++) {
    final isTable =
        _isRow(lines[i]) && i + 1 < lines.length && _isDivider(lines[i + 1]);
    if (!isTable) {
      output.add(lines[i]);
      continue;
    }

    final headers = _cells(lines[i]);
    final caption = _caption(output);
    var next = i + 2;
    for (; next < lines.length && _isRow(lines[next]); next++) {
      output.add(_describeRow(caption, headers, _cells(lines[next])));
    }
    output.add('');
    i = next - 1;
  }
  return output.join('\n');
}

bool _isRow(String line) => line.trimLeft().startsWith('|');

final _divider = RegExp(
  r'^\s*\|?(\s*:?-{3,}:?\s*\|)+\s*(:?-{3,}:?\s*)?\|?\s*$',
);

bool _isDivider(String line) => _divider.hasMatch(line);

List<String> _cells(String line) {
  var row = line.trim();
  if (row.startsWith('|')) row = row.substring(1);
  if (row.endsWith('|')) row = row.substring(0, row.length - 1);
  return [
    for (final cell in row.split('|'))
      cell.replaceAll('**', '').replaceAll('__', '').trim(),
  ];
}

/// The table's name: the nearest heading or short title line among the few
/// lines above it, such as "Historical growth" above an introductory
/// sentence.
String? _caption(List<String> previousLines) {
  final recent = previousLines.reversed
      .where((line) => line.trim().isNotEmpty)
      .take(3);
  for (final line in recent) {
    final isHeading = line.trimLeft().startsWith('#');
    final caption = line
        .replaceFirst(RegExp(r'^\s*#+\s*'), '')
        .replaceAll('*', '')
        .trim();
    final looksLikeTitle =
        caption.isNotEmpty &&
        caption.length <= 60 &&
        !caption.endsWith('.') &&
        !caption.endsWith(':');
    if (isHeading || looksLikeTitle) return caption;
  }
  return null;
}

String _describeRow(String? caption, List<String> headers, List<String> row) {
  final name = row.isEmpty ? '' : row.first;
  final values = [
    for (var column = 1; column < row.length; column++)
      if (row[column].isNotEmpty)
        column < headers.length && headers[column].isNotEmpty
            ? '${headers[column]} ${row[column]}'
            : row[column],
  ];
  final label = caption == null ? name : '$caption, $name';
  final sentence = values.isEmpty ? label : '$label: ${values.join('; ')}';
  return sentence.endsWith('.') ? sentence : '$sentence.';
}
