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

  /// Passages given to the model with each question.
  static const retrievalTopK = 4;

  /// Minimum cosine similarity for a passage to count as relevant.
  ///
  /// Measured with EmbeddingGemma 2 Text 270M: questions scored 0.79–0.86
  /// against the passage that answers them and 0.50–0.64 against unrelated
  /// passages, so 0.68 sits in the gap.
  static const minSimilarity = 0.68;

  /// File types that can be imported. Their text is read as UTF-8.
  static const importExtensions = ['txt', 'md', 'markdown'];

  /// macOS needs Uniform Type Identifiers for the file dialog filter.
  static const importTypeIdentifiers = [
    'public.plain-text',
    'net.daringfireball.markdown',
  ];

  /// Larger files are refused: a personal note this size is unusual and
  /// would take a long time to embed.
  static const maxImportBytes = 5 * 1000 * 1000;
}
