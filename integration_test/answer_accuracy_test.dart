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

import '../test/fixtures/northstar_cases.dart';
import '../test/fixtures/project_northstar.dart';

/// Answer accuracy on the Project Northstar document with the real models.
/// Retrieval and answer generation are checked in separate tests. Both models
/// must be installed (run the inference and embedding tests first).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late KnowledgeBaseDatabase database;
  late EmbeddingService embeddings;
  late InferenceService inference;
  late KnowledgeRetriever retriever;

  setUpAll(() async {
    await InferenceService.initialize();
    inference = InferenceService();
    embeddings = EmbeddingService();
    directory = await Directory.systemTemp.createTemp('northstar');
    database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: AiConfig.embeddingProfile,
    );
    await DocumentIndexer(database, embeddings).addDocument(
      title: 'Creator Growth Strategy: Project Northstar',
      text: projectNorthstarMarkdown,
    );
    retriever = KnowledgeRetriever(database, embeddings);
  });

  tearDownAll(() async {
    await database.close();
    await directory.delete(recursive: true);
    await embeddings.unload();
    await inference.unload();
  });

  testWidgets('retrieval finds the passages that answer each question', (
    tester,
  ) async {
    final failures = <String>[];
    for (final testCase in northstarCases) {
      final expected = testCase.retrieved;
      if (expected == null) continue;
      final retrieval = await retriever.retrieve(testCase.question);
      final found = retrieval.hits.any((h) => h.chunk.text.contains(expected));
      debugPrint(
        'RETRIEVAL ${found ? 'ok  ' : 'FAIL'} ${testCase.question} → '
        '${retrieval.hits.map((h) => '#${h.chunk.index} '
            '${h.similarity.toStringAsFixed(2)}').join(', ')}',
      );
      if (!found) failures.add(testCase.question);
    }
    expect(failures, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('Gemma answers correctly from the retrieved passages', (
    tester,
  ) async {
    final failures = <String>[];
    for (final testCase in northstarCases) {
      final retrieval = await retriever.retrieve(testCase.question);
      final chat = await inference.openChat(
        systemInstruction: ragSystemInstruction,
      );
      final answer =
          (await chat
                  .send(buildRagPrompt(testCase.question, retrieval))
                  .toList())
              .join();
      await chat.close();

      final lower = answer.toLowerCase();
      final missing = [
        for (final text in testCase.answerContains)
          if (!lower.contains(text.toLowerCase())) text,
      ];
      final anyOk =
          testCase.answerContainsAny.isEmpty ||
          testCase.answerContainsAny.any((t) => lower.contains(t));
      final usesLatex = answer.contains(r'$$') || answer.contains(r'\frac');
      final allowed = testCase.answerPercentages;
      final wrongPercentages = allowed == null
          ? const <String>[]
          : [
              for (final match in RegExp(
                r'(\d+(?:\.\d+)?)\s*%',
              ).allMatches(answer))
                if (!allowed.any(
                  (p) => (double.parse(match.group(1)!) - p).abs() < 0.006,
                ))
                  match.group(0)!,
            ];
      final ok =
          missing.isEmpty && anyOk && !usesLatex && wrongPercentages.isEmpty;
      debugPrint(
        'ANSWER ${ok ? 'ok  ' : 'FAIL'} ${testCase.question}\n'
        '  ${answer.replaceAll('\n', ' ⏎ ')}',
      );
      if (!ok) {
        failures.add(
          '${testCase.question} (missing: $missing, latex: $usesLatex, '
          'other percentages: $wrongPercentages)',
        );
      }
    }
    expect(failures, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
