abstract final class KnowledgeBaseConfig {
  /// Upper bound for one chunk. EmbeddingGemma accepts 1024 tokens; 800
  /// characters stays well below that even for scripts where one character
  /// is close to one token, and keeps passages focused for retrieval.
  static const chunkMaxChars = 800;

  /// Text repeated at the start of the next chunk so that a sentence cut at a
  /// boundary is still found with its context.
  static const chunkOverlapChars = 120;

  /// Passages embedded per call, which is also how often progress updates.
  static const embeddingBatchSize = 8;
}
