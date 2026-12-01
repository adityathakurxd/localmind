enum IndexingStatus { pending, indexing, indexed, failed }

/// A file or note the user added to the knowledge base.
class KnowledgeDocument {
  const KnowledgeDocument({
    required this.id,
    required this.title,
    required this.contentHash,
    required this.sizeBytes,
    required this.status,
    required this.chunkCount,
    required this.createdAt,
    required this.updatedAt,
    this.sourcePath,
    this.errorMessage,
  });

  final int id;
  final String title;
  final String? sourcePath;

  /// SHA-256 of the document text, used to detect duplicates.
  final String contentHash;
  final int sizeBytes;
  final IndexingStatus status;
  final int chunkCount;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// A passage of a document, the unit that is embedded and retrieved.
class DocumentChunk {
  const DocumentChunk({
    required this.id,
    required this.documentId,
    required this.index,
    required this.text,
  });

  /// `<documentId>:<index>`, shared with the vector store.
  final String id;
  final int documentId;
  final int index;
  final String text;

  static String idFor(int documentId, int index) => '$documentId:$index';
}

/// A chunk's text together with its embedding, ready to be stored.
class EmbeddedChunk {
  const EmbeddedChunk({required this.text, required this.embedding});

  final String text;
  final List<double> embedding;
}

/// A chunk returned by similarity search.
class SearchHit {
  const SearchHit({
    required this.chunk,
    required this.documentTitle,
    required this.similarity,
  });

  final DocumentChunk chunk;
  final String documentTitle;

  /// Cosine similarity: 1 is identical, 0 is unrelated.
  final double similarity;
}
