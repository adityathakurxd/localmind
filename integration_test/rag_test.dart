import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:localmind/core/constants/ai_config.dart';
import 'package:localmind/features/knowledge_base/document_indexer.dart';
import 'package:localmind/features/knowledge_base/knowledge_retriever.dart';
import 'package:localmind/features/knowledge_base/rag_prompt.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/database/knowledge_base_database.dart';
import 'package:localmind/services/embeddings/embedding_service.dart';

/// Full retrieval-augmented generation on device: EmbeddingGemma indexes and
/// searches, Gemma answers from the retrieved passages. Both models must be
/// installed (run the inference and embedding tests first).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Gemma answers from the user\'s documents', (tester) async {
    String memory(String stage) {
      final mb = ProcessInfo.currentRss / (1024 * 1024);
      final peak = ProcessInfo.maxRss / (1024 * 1024);
      final line =
          'MEMORY $stage: rss=${mb.toStringAsFixed(0)} MB '
          'peak=${peak.toStringAsFixed(0)} MB';
      debugPrint(line);
      return line;
    }

    memory('start');
    await InferenceService.initialize();
    final inference = InferenceService();
    final loadWatch = Stopwatch()..start();
    await inference.load();
    debugPrint('TIMING chat model load: ${loadWatch.elapsed}');
    memory('chat model loaded');
    loadWatch.reset();
    await EmbeddingService().load();
    debugPrint('TIMING embedding model load: ${loadWatch.elapsed}');
    final embeddings = EmbeddingService();
    final directory = await Directory.systemTemp.createTemp('rag_e2e');
    final database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: AiConfig.embeddingProfile,
    );
    memory('both models loaded');
    final indexer = DocumentIndexer(database, embeddings);
    final retriever = KnowledgeRetriever(database, embeddings);

    Future<(Retrieval, String)> ask(String question) async {
      final retrieval = await retriever.retrieve(question);
      final chat = await inference.openChat(
        systemInstruction: ragSystemInstruction,
      );
      final watch = Stopwatch()..start();
      final answer =
          (await chat.send(buildRagPrompt(question, retrieval)).toList())
              .join();
      await chat.close();
      debugPrint(
        'Q: $question\n  outcome=${retrieval.outcome.name} '
        'sources=${retrieval.hits.map((h) => '${h.documentTitle} '
            '${h.similarity.toStringAsFixed(2)}').toList()} '
        'time=${watch.elapsed}\n  A: $answer',
      );
      return (retrieval, answer);
    }

    // With nothing indexed LocalMind must still work as a normal assistant.
    final (empty, itinerary) = await ask(
      'I am travelling to Vietnam, can you provide a 10 day itinerary to '
      'HCMC and Phu Quoc?',
    );
    expect(empty.outcome, RetrievalOutcome.emptyKnowledgeBase);
    expect(itinerary.length, greaterThan(400));
    expect(itinerary.toLowerCase(), contains('phu quoc'));
    expect(itinerary.toLowerCase(), isNot(contains('document')));

    // Facts the model cannot know on its own.
    await indexer.addDocument(
      title: 'Team offsite',
      text:
          'The Zephyr team offsite takes place on 14 March in Porto. We '
          'meet at 9:30 in the Douro meeting room on the third floor. Bring '
          'your laptop charger; lunch is at Café Majestic.',
    );
    await indexer.addDocument(
      title: 'Wi-Fi notes',
      text:
          'The office Wi-Fi network is called Kestrel-5G and the guest '
          'password changes every Monday. Ask Priya for the current one.',
    );

    final (offsite, offsiteAnswer) = await ask(
      'Which meeting room is the offsite in?',
    );
    expect(offsite.outcome, RetrievalOutcome.grounded);
    expect(offsite.hits.first.documentTitle, 'Team offsite');
    expect(offsiteAnswer.toLowerCase(), contains('douro'));

    final (wifi, wifiAnswer) = await ask('What is the Wi-Fi network name?');
    expect(wifi.hits.first.documentTitle, 'Wi-Fi notes');
    expect(wifiAnswer, contains('Kestrel'));

    final (unrelated, capital) = await ask('What is the capital of Australia?');
    expect(unrelated.outcome, RetrievalOutcome.noMatches);
    expect(capital, contains('Canberra'));
    memory('after three answers');

    final bulk = Stopwatch()..start();
    final bulkResult = await indexer.addDocument(
      title: 'Long notes',
      text: List.generate(
        200,
        (i) =>
            'Meeting $i: the team discussed milestone $i, agreed on owners '
            'and deadlines, and noted risks about scope, testing and release '
            'dates for the quarter.',
      ).join('\n\n'),
    );
    debugPrint(
      'TIMING indexed ${bulkResult.document.chunkCount} passages '
      '(${bulkResult.document.sizeBytes} bytes) in ${bulk.elapsed}',
    );
    memory('after indexing long document');

    await database.close();
    await directory.delete(recursive: true);
    await embeddings.unload();
    await inference.unload();
  }, timeout: const Timeout(Duration(minutes: 20)));
}
