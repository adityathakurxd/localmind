import 'package:localmind/features/knowledge_base/knowledge_retriever.dart';
import 'package:localmind/services/database/entities.dart';

class FakeKnowledgeRetriever implements KnowledgeRetriever {
  FakeKnowledgeRetriever([
    this.result = const Retrieval(RetrievalOutcome.emptyKnowledgeBase),
  ]);

  Retrieval result;
  final questions = <String>[];

  @override
  int get topK => 4;

  @override
  double get minSimilarity => 0.68;

  @override
  Future<Retrieval> retrieve(String question) async {
    questions.add(question);
    return result;
  }
}

SearchHit hit(String title, String text, {double similarity = 0.8}) =>
    SearchHit(
      chunk: DocumentChunk(id: '1:0', documentId: 1, index: 0, text: text),
      documentTitle: title,
      similarity: similarity,
    );
