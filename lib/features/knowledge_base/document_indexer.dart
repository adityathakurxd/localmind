import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/knowledge_base_config.dart';
import '../../core/errors/error_messages.dart';
import '../../services/database/entities.dart';
import '../../services/database/knowledge_base_database.dart';
import '../../services/embeddings/embedding_service.dart';
import 'document_normalizer.dart';
import 'text_chunker.dart';

/// Called while a document is indexed, with the fraction of passages done.
typedef IndexingProgress = void Function(
  KnowledgeDocument document,
  double fraction,
);

class IndexResult {
  const IndexResult(this.document, {this.isDuplicate = false});

  final KnowledgeDocument document;

  /// True when identical content was already indexed; nothing was added.
  final bool isDuplicate;
}

class EmptyDocumentException implements Exception {
  const EmptyDocumentException();

  @override
  String toString() => 'The document contains no text.';
}

/// Turns text into searchable passages: chunk, embed, store.
class DocumentIndexer {
  DocumentIndexer(this._database, this._embeddings);

  final KnowledgeBaseDatabase _database;
  final EmbeddingService _embeddings;

  /// Adds a document and indexes it.
  ///
  /// Identical text is detected by its SHA-256 hash: an indexed copy is
  /// returned as a duplicate, and a copy whose indexing failed is indexed
  /// again. Indexing failures are recorded on the document, not thrown.
  Future<IndexResult> addDocument({
    required String title,
    required String text,
    String? sourcePath,
    IndexingProgress? onProgress,
  }) async {
    final content = text.trim();
    if (content.isEmpty) throw const EmptyDocumentException();

    final hash = sha256.convert(utf8.encode(content)).toString();
    final existing = await _database.findDocumentByHash(hash);
    if (existing != null) {
      if (existing.status == IndexingStatus.indexed) {
        return IndexResult(existing, isDuplicate: true);
      }
      return IndexResult(await reindex(existing.id, onProgress: onProgress));
    }

    final document = await _database.insertDocument(
      title: title.trim().isEmpty ? 'Untitled' : title.trim(),
      contentHash: hash,
      sizeBytes: utf8.encode(content).length,
      sourcePath: sourcePath,
      content: content,
    );
    return IndexResult(await _index(document, content, onProgress));
  }

  /// Indexes a stored document again, for example after a failure.
  Future<KnowledgeDocument> reindex(
    int documentId, {
    IndexingProgress? onProgress,
  }) async {
    final document = await _database.getDocument(documentId);
    final content = await _database.getDocumentContent(documentId);
    if (document == null || content == null) {
      throw StateError('Document $documentId has no stored text.');
    }
    return _index(document, content, onProgress);
  }

  Future<KnowledgeDocument> _index(
    KnowledgeDocument document,
    String content,
    IndexingProgress? onProgress,
  ) async {
    await _database.updateStatus(document.id, IndexingStatus.indexing);
    onProgress?.call(document, 0);
    try {
      final passages = chunkText(normalizeDocument(content));
      final embedded = <EmbeddedChunk>[];
      for (var start = 0; start < passages.length;) {
        final batch = passages
            .skip(start)
            .take(KnowledgeBaseConfig.embeddingBatchSize)
            .toList();
        final vectors = await _embeddings.embedDocuments(batch);
        for (final (i, vector) in vectors.indexed) {
          embedded.add(EmbeddedChunk(text: batch[i], embedding: vector));
        }
        start += batch.length;
        onProgress?.call(document, start / passages.length);
      }
      await _database.saveChunks(document.id, embedded);
      await _database.updateStatus(document.id, IndexingStatus.indexed);
    } catch (error) {
      await _database.updateStatus(
        document.id,
        IndexingStatus.failed,
        errorMessage: describeError(error),
      );
    }
    return (await _database.getDocument(document.id))!;
  }
}

final documentIndexerProvider = FutureProvider<DocumentIndexer>(
  (ref) async => DocumentIndexer(
    await ref.watch(knowledgeBaseDatabaseProvider.future),
    ref.watch(embeddingServiceProvider),
  ),
);
