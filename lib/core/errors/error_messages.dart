import 'package:flutter_edge_ai/flutter_edge_ai.dart';

/// Turns errors from the AI stack into short messages for the UI.
String describeError(Object error) {
  return switch (error) {
    DownloadException(error: NetworkError()) =>
      'The download was interrupted. Check your internet connection and retry.',
    DownloadException(error: CanceledError()) => 'The download was cancelled.',
    DownloadException(error: RateLimitedError()) =>
      'The download server is busy. Wait a few minutes and retry.',
    DownloadException(error: ServerError(:final statusCode)) =>
      'The download server returned an error ($statusCode). Retry later.',
    DownloadException(error: final downloadError) =>
      downloadError.toUserMessage(),
    NoActiveModelError() => 'No model is installed yet.',
    EmbeddingInputTooLongException() =>
      'A passage was too long for the embedding model.',
    EmbeddingLoadException() =>
      'The embedding model could not be loaded. Check it on the Settings page.',
    ContextLimitException() =>
      'This conversation is too long for the model. Start a new chat.',
    FormatException(:final message) => message,
    _ => error.toString(),
  };
}
