/// Exact arithmetic for questions about numbers in the user's documents.
///
/// Small language models set up calculations correctly but often get the
/// digits wrong. This reads labelled values from retrieved passages, works
/// out which calculation the question asks for, and computes it in Dart. The
/// results are handed to the model, which only has to explain them.
///
/// It understands lines in the format `normalizeDocument` produces for table
/// rows, e.g. `Historical growth, April 2026: Subscribers 15,800; Monthly
/// Views 132,000.` Other questions get no calculations.
library;

/// One labelled value, such as April 2026 → 15,800 subscribers.
class DataPoint {
  const DataPoint(this.label, this.value, {this.prefix = '', this.suffix = ''});

  final String label;
  final double value;

  /// Unit written before or after the number, such as `₹` or `%`.
  final String prefix;
  final String suffix;

  String get formatted => '$prefix${formatNumber(value)}$suffix';
}

/// The values of one metric across rows, in document order.
class Series {
  Series(this.metric, this.caption);

  final String metric;
  final String? caption;
  final points = <DataPoint>[];
}

/// Calculations that answer [question] from [passages], as sentences, or
/// an empty list when the question needs none.
List<String> verifiedCalculations(String question, List<String> passages) {
  final words = _words(question);
  final series = _bestSeries(words, extractSeries(passages));
  if (series == null || series.points.length < 2) return const [];

  final asksChange = words.any(_changeWords.contains);
  final asksMost = words.any(_mostWords.contains);
  final asksLeast = words.any(_leastWords.contains);
  final mentioned = [
    for (final (index, point) in series.points.indexed)
      if (_labelWords(point.label).any(words.contains)) index,
  ];
  final range = mentioned.length >= 2
      ? series.points.sublist(mentioned.first, mentioned.last + 1)
      : series.points;

  return [
    if (asksChange && mentioned.length >= 2) _change(series, range),
    if (asksChange && (asksMost || asksLeast))
      _largestStep(series, range, largest: !asksLeast),
    if (!asksChange && (asksMost || asksLeast))
      _extreme(series, range, highest: !asksLeast),
  ];
}

/// Every numeric series found in table-row lines of [passages].
List<Series> extractSeries(List<String> passages) {
  final byKey = <String, Series>{};
  for (final passage in passages) {
    for (final line in passage.split('\n')) {
      final colon = line.indexOf(': ');
      if (colon < 0) continue;
      final head = line.substring(0, colon);
      final comma = head.lastIndexOf(', ');
      final caption = comma < 0 ? null : head.substring(0, comma).trim();
      final label = (comma < 0 ? head : head.substring(comma + 2)).trim();
      var rest = line.substring(colon + 2).trim();
      if (rest.endsWith('.')) rest = rest.substring(0, rest.length - 1);

      for (final segment in rest.split('; ')) {
        final match = _measure.firstMatch(segment.trim());
        if (match == null) continue;
        final metric = match.group(1)!.trim();
        final key = '${caption ?? ''}|$metric';
        final series = byKey.putIfAbsent(key, () => Series(metric, caption));
        if (series.points.any((p) => p.label == label)) continue;
        series.points.add(
          DataPoint(
            label,
            double.parse(match.group(3)!.replaceAll(',', '')),
            prefix: match.group(2) ?? '',
            suffix: match.group(4) ?? '',
          ),
        );
      }
    }
  }
  return byKey.values.where((s) => s.points.length >= 2).toList();
}

/// "Monthly Views 132,000", "Monthly Revenue ₹18,500", "Share 32%".
final _measure = RegExp(
  r'^([A-Za-z][A-Za-z .()/-]*?)\s+(₹|\$|€|£)?(-?\d[\d,]*(?:\.\d+)?)(%)?$',
);

const _changeWords = {
  'increase',
  'increased',
  'growth',
  'grow',
  'grew',
  'change',
  'changed',
  'difference',
  'rise',
  'rose',
  'decrease',
  'decreased',
  'drop',
  'dropped',
  'gain',
  'gained',
  'decline',
  'declined',
};
const _mostWords = {
  'biggest',
  'largest',
  'highest',
  'most',
  'greatest',
  'maximum',
  'peak',
  'best',
  'top',
};
const _leastWords = {
  'smallest',
  'lowest',
  'least',
  'fewest',
  'minimum',
  'worst',
};

Set<String> _words(String text) => {
  for (final word in text.toLowerCase().split(RegExp(r'[^a-z0-9]+')))
    if (word.isNotEmpty) _stem(word),
};

String _stem(String word) => word.length > 3 && word.endsWith('s')
    ? word.substring(0, word.length - 1)
    : word;

Iterable<String> _labelWords(String label) =>
    _words(label).where((w) => w.length >= 3 && int.tryParse(w) == null);

/// The series whose metric the question names. The last word of the metric
/// (the noun, "Views" in "Monthly Views") must appear; more matching words
/// win.
Series? _bestSeries(Set<String> questionWords, List<Series> candidates) {
  Series? best;
  var bestScore = 0;
  for (final series in candidates) {
    final metricWords = _words(series.metric).toList();
    if (metricWords.isEmpty || !questionWords.contains(metricWords.last)) {
      continue;
    }
    final score = metricWords.where(questionWords.contains).length;
    if (score > bestScore) {
      best = series;
      bestScore = score;
    }
  }
  return best;
}

String _change(Series series, List<DataPoint> range) {
  final first = range.first;
  final last = range.last;
  final difference = last.value - first.value;
  final percent = first.value == 0 ? null : difference / first.value * 100;
  final unit = first.suffix == '%' ? ' percentage points' : '';
  return '${series.metric} from ${first.label} to ${last.label}: '
      '${first.formatted} → ${last.formatted}. '
      'Change: ${_signed(difference, first)}$unit'
      '${percent == null || unit.isNotEmpty ? '' : ' (${_signedPercent(percent)})'}.';
}

String _largestStep(
  Series series,
  List<DataPoint> range, {
  required bool largest,
}) {
  final steps = [
    for (var i = 1; i < range.length; i++)
      (
        from: range[i - 1],
        to: range[i],
        change: range[i].value - range[i - 1].value,
      ),
  ];
  final pick = steps.reduce(
    (a, b) => (largest ? b.change > a.change : b.change < a.change) ? b : a,
  );
  final all = steps
      .map((s) => '${s.to.label} ${_signed(s.change, s.to)}')
      .join('; ');
  return 'Change in ${series.metric} from one row to the next: $all. '
      '${largest ? 'Largest' : 'Smallest'} increase: ${pick.to.label} '
      '(${_signed(pick.change, pick.to)}, from ${pick.from.formatted} in '
      '${pick.from.label} to ${pick.to.formatted}).';
}

String _extreme(Series series, List<DataPoint> range, {required bool highest}) {
  final pick = range.reduce(
    (a, b) => (highest ? b.value > a.value : b.value < a.value) ? b : a,
  );
  final all = range.map((p) => '${p.label} ${p.formatted}').join('; ');
  return '${highest ? 'Highest' : 'Lowest'} ${series.metric}: ${pick.label} '
      'with ${pick.formatted}. All values: $all.';
}

String _signed(double value, DataPoint unit) =>
    '${value < 0 ? '−' : '+'}${unit.prefix}${formatNumber(value.abs())}${unit.suffix}';

String _signedPercent(double percent) =>
    '${percent < 0 ? '−' : '+'}${percent.abs().toStringAsFixed(2)}%';

/// 13350 → "13,350"; 4.25 → "4.25".
String formatNumber(double value) {
  final rounded = (value * 100).round() / 100;
  final whole = rounded.truncate().abs();
  final grouped = whole.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  final fraction = (rounded.abs() - whole).toStringAsFixed(2).substring(1);
  final sign = rounded < 0 ? '-' : '';
  return fraction == '.00'
      ? '$sign$grouped'
      : '$sign$grouped${fraction.replaceFirst(RegExp(r'0$'), '')}';
}
