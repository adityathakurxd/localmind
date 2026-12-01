import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:localmind/core/constants/ai_config.dart';
import 'package:localmind/features/knowledge_base/document_indexer.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/database/entities.dart';
import 'package:localmind/services/database/knowledge_base_database.dart';
import 'package:localmind/services/embeddings/embedding_service.dart';

/// Runs EmbeddingGemma on this machine and indexes real text end to end.
/// The model must be installed unless the test is started with
/// `--dart-define=ALLOW_MODEL_DOWNLOAD=true`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  double cosine(List<double> a, List<double> b) {
    var dot = 0.0, na = 0.0, nb = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }
    return dot / (sqrt(na) * sqrt(nb));
  }

  testWidgets('EmbeddingGemma embeds and the knowledge base retrieves', (
    tester,
  ) async {
    await InferenceService.initialize();
    final embeddings = EmbeddingService();

    if (!await embeddings.isInstalled()) {
      const allowDownload = bool.fromEnvironment('ALLOW_MODEL_DOWNLOAD');
      expect(allowDownload, isTrue, reason: 'Install the embedder first.');
      await embeddings.install(onProgress: (_) {});
    }
    await embeddings.load();
    debugPrint('embedder on ${embeddings.activeBackend}');

    final passages = await embeddings.embedDocuments([
      'To cook pasta, boil salted water and cook until al dente.',
      'Flutter builds user interfaces from a tree of widgets.',
    ]);
    final query = await embeddings.embedQuery(
      'How long should I boil noodles?',
    );
    expect(query, hasLength(AiConfig.embeddingModel.dimension));
    final pasta = cosine(query, passages[0]);
    final flutter = cosine(query, passages[1]);
    debugPrint('similarity pasta=$pasta flutter=$flutter');
    expect(pasta, greaterThan(flutter));

    final directory = await Directory.systemTemp.createTemp('kb_e2e');
    final database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: AiConfig.embeddingProfile,
    );
    final indexer = DocumentIndexer(database, embeddings);
    final watch = Stopwatch()..start();
    final travel = await indexer.addDocument(
      title: 'Lisbon trip',
      text: List.generate(
        20,
        (i) =>
            'Day $i in Lisbon: we took tram 28 up to the castle, ate '
            'pastéis de nata in Belém and watched the sunset over the Tagus.',
      ).join('\n\n'),
    );
    await indexer.addDocument(
      title: 'Garden',
      text:
          'Tomatoes need full sun, regular watering and support stakes. '
          'Prune the suckers to keep the plant productive.',
    );
    debugPrint(
      'indexed ${travel.document.chunkCount} passages in ${watch.elapsed}',
    );
    expect(travel.document.status, IndexingStatus.indexed);

    final hits = await database.search(
      await embeddings.embedQuery('Which tram goes to the castle?'),
      topK: 3,
    );
    debugPrint(
      hits
          .map((h) => '${h.documentTitle} ${h.similarity.toStringAsFixed(3)}')
          .join(', '),
    );
    expect(hits.first.documentTitle, 'Lisbon trip');

    await database.close();
    await directory.delete(recursive: true);
    await embeddings.unload();
  }, timeout: const Timeout(Duration(minutes: 30)));
}
