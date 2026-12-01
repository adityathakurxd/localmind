import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/knowledge_base_config.dart';
import '../../services/database/entities.dart';
import '../../services/database/knowledge_base_database.dart';
import '../../services/embeddings/embedding_service.dart';

enum RetrievalOutcome {
  /// Relevant passages were found and given to the model.
  grounded,

  /// The knowledge base has documents, but none match the question.
  noMatches,

  /// Nothing has been indexed yet.
  emptyKnowledgeBase,

  /// Search could not run, for example because the embedding model is
  /// missing.
  unavailable,
}

class Retrieval {
  const Retrieval(this.outcome, [this.hits = const []]);

  final RetrievalOutcome outcome;
  final List<SearchHit> hits;
}

/// Finds the passages of the knowledge base that answer a question.
class KnowledgeRetriever {
  KnowledgeRetriever(
    this._database,
    this._embeddings, {
    this.topK = KnowledgeBaseConfig.retrievalTopK,
    this.minSimilarity = KnowledgeBaseConfig.minSimilarity,
  });

  final KnowledgeBaseDatabase _database;
  final EmbeddingService _embeddings;
  final int topK;
  final double minSimilarity;

  Future<Retrieval> retrieve(String question) async {
    if (await _database.vectorCount() == 0) {
      return const Retrieval(RetrievalOutcome.emptyKnowledgeBase);
    }
    try {
      final query = await _embeddings.embedQuery(question);
      final hits = await _database.search(
        query,
        topK: topK,
        threshold: minSimilarity,
      );
      return hits.isEmpty
          ? const Retrieval(RetrievalOutcome.noMatches)
          : Retrieval(RetrievalOutcome.grounded, hits);
    } catch (_) {
      return const Retrieval(RetrievalOutcome.unavailable);
    }
  }
}

final knowledgeRetrieverProvider = FutureProvider<KnowledgeRetriever>(
  (ref) async => KnowledgeRetriever(
    await ref.watch(knowledgeBaseDatabaseProvider.future),
    ref.watch(embeddingServiceProvider),
  ),
);
