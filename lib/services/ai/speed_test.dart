import '../../core/constants/ai_config.dart';

enum SpeedRating { fast, usable, slow }

/// How fast Gemma runs on this computer, measured by a short generation.
class SpeedTestResult {
  const SpeedTestResult({
    required this.backend,
    required this.tokensPerSecond,
    required this.timeToFirstToken,
    required this.measuredAt,
    this.cpuPercent,
  });

  /// `gpu` or `cpu`.
  final String backend;
  final double tokensPerSecond;
  final Duration timeToFirstToken;
  final DateTime measuredAt;

  /// CPU usage while generating, in percent of one core. Null where the OS
  /// value is not available.
  final double? cpuPercent;

  SpeedRating get rating => tokensPerSecond >= AiConfig.fastTokensPerSecond
      ? SpeedRating.fast
      : tokensPerSecond >= AiConfig.usableTokensPerSecond
      ? SpeedRating.usable
      : SpeedRating.slow;

  Map<String, Object?> toJson() => {
    'backend': backend,
    'tokensPerSecond': tokensPerSecond,
    'timeToFirstTokenMs': timeToFirstToken.inMilliseconds,
    'measuredAt': measuredAt.toIso8601String(),
    'cpuPercent': cpuPercent,
  };

  static SpeedTestResult fromJson(Map<String, Object?> json) => SpeedTestResult(
    backend: json['backend'] as String,
    tokensPerSecond: (json['tokensPerSecond'] as num).toDouble(),
    timeToFirstToken: Duration(milliseconds: json['timeToFirstTokenMs'] as int),
    measuredAt: DateTime.parse(json['measuredAt'] as String),
    cpuPercent: (json['cpuPercent'] as num?)?.toDouble(),
  );
}

/// Speed and CPU usage of one answer.
class AnswerStats {
  const AnswerStats({
    required this.tokens,
    required this.duration,
    this.cpuPercent,
  });

  final int tokens;
  final Duration duration;
  final double? cpuPercent;

  double get tokensPerSecond => duration == Duration.zero
      ? 0
      : tokens / (duration.inMicroseconds / Duration.microsecondsPerSecond);
}
