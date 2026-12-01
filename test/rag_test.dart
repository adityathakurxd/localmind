import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/chat/chat_controller.dart';
import 'package:localmind/features/knowledge_base/document_indexer.dart';
import 'package:localmind/features/knowledge_base/knowledge_retriever.dart';
import 'package:localmind/features/knowledge_base/rag_prompt.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/database/knowledge_base_database.dart';
import 'package:localmind/services/embeddings/embedding_service.dart';
import 'package:localmind/services/storage/app_preferences.dart';

import 'helpers/fake_embedding_service.dart';
import 'helpers/fake_inference_service.dart';
import 'helpers/fake_knowledge_retriever.dart';
import 'helpers/test_app.dart';
import 'helpers/vector_store_setup.dart';

void main() {
  group('buildRagPrompt', () {
    test('numbers the excerpts and ends with the question', () {
      final prompt = buildRagPrompt(
        'When is the offsite?',
        Retrieval(RetrievalOutcome.grounded, [
          hit('Offsite plan', 'The offsite is on March 14.'),
          hit('Travel', 'Flights land at 8am.'),
        ]),
      );

      expect(prompt, contains('[1] From "Offsite plan":'));
      expect(prompt, contains('The offsite is on March 14.'));
      expect(prompt, contains('[2] From "Travel":'));
      expect(prompt, endsWith('Question: When is the offsite?'));
    });

    test('sends the plain question when nothing is relevant', () {
      for (final outcome in [
        RetrievalOutcome.noMatches,
        RetrievalOutcome.emptyKnowledgeBase,
        RetrievalOutcome.unavailable,
      ]) {
        final prompt = buildRagPrompt(
          'Plan a trip to Vietnam',
          Retrieval(outcome),
        );

        expect(prompt, 'Plan a trip to Vietnam', reason: outcome.name);
      }
    });
  });

  group('KnowledgeRetriever', () {
    late Directory directory;
    late KnowledgeBaseDatabase database;
    late FakeEmbeddingService embeddings;
    late KnowledgeRetriever retriever;

    setUpAll(useHostVec0Library);

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('retriever_test');
      database = await KnowledgeBaseDatabase.open(
        directory: directory.path,
        profile: FakeEmbeddingService.profile,
      );
      embeddings = FakeEmbeddingService();
      retriever = KnowledgeRetriever(database, embeddings, minSimilarity: 0.5);
    });

    tearDown(() async {
      await database.close();
      await directory.delete(recursive: true);
    });

    Future<void> addNotes() async {
      final indexer = DocumentIndexer(database, embeddings);
      await indexer.addDocument(
        title: 'Router manual',
        text: 'Reset the router by holding the reset button for ten seconds.',
      );
      await indexer.addDocument(
        title: 'Garden',
        text: 'Tomatoes need full sun and regular watering.',
      );
    }

    test('reports an empty knowledge base without embedding', () async {
      final result = await retriever.retrieve('anything');

      expect(result.outcome, RetrievalOutcome.emptyKnowledgeBase);
      expect(embeddings.queries, isEmpty);
    });

    test('returns matching passages', () async {
      await addNotes();

      final result = await retriever.retrieve('How do I reset the router?');

      expect(result.outcome, RetrievalOutcome.grounded);
      expect(result.hits.first.documentTitle, 'Router manual');
      expect(
        result.hits.every((h) => h.similarity >= retriever.minSimilarity),
        isTrue,
      );
    });

    test('reports when nothing is relevant', () async {
      await addNotes();

      final result = await retriever.retrieve('quantum chromodynamics');

      expect(result.outcome, RetrievalOutcome.noMatches);
    });

    test('reports search as unavailable when embedding fails', () async {
      await addNotes();
      embeddings.failQueries = true;

      final result = await retriever.retrieve('reset router');

      expect(result.outcome, RetrievalOutcome.unavailable);
    });
  });

  group('ChatController with retrieval', () {
    late FakeInferenceService inference;
    late FakeKnowledgeRetriever retriever;
    late AppPreferences preferences;

    setUp(() async {
      inference = FakeInferenceService(installed: true, replyTokens: ['OK']);
      retriever = FakeKnowledgeRetriever();
      preferences = await createTestPreferences();
    });

    ProviderContainer createContainer() {
      final container = ProviderContainer(
        overrides: [
          appPreferencesProvider.overrideWithValue(preferences),
          inferenceServiceProvider.overrideWithValue(inference),
          embeddingServiceProvider.overrideWithValue(FakeEmbeddingService()),
          knowledgeRetrieverProvider.overrideWith((ref) async => retriever),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('sends the retrieved passages and attaches them as sources', () async {
      retriever.result = Retrieval(RetrievalOutcome.grounded, [
        hit('Offsite plan', 'The offsite is on March 14 in Lisbon.'),
      ]);
      final container = createContainer();

      await container
          .read(chatControllerProvider.notifier)
          .send('When is the offsite?');

      expect(retriever.questions, ['When is the offsite?']);
      expect(inference.sentMessages.single, contains('March 14 in Lisbon'));
      expect(inference.openedInstructions.single, ragSystemInstruction);

      final messages = container.read(chatControllerProvider).messages;
      expect(messages.first.text, 'When is the offsite?');
      expect(messages.last.text, 'OK');
      expect(messages.last.retrieval?.outcome, RetrievalOutcome.grounded);
      expect(
        messages.last.retrieval?.hits.single.documentTitle,
        'Offsite plan',
      );
    });

    test('answers without context when nothing matches', () async {
      retriever.result = const Retrieval(RetrievalOutcome.noMatches);
      final container = createContainer();

      await container
          .read(chatControllerProvider.notifier)
          .send('Capital of Australia?');

      expect(inference.sentMessages.single, 'Capital of Australia?');
      final reply = container.read(chatControllerProvider).messages.last;
      expect(reply.retrieval?.outcome, RetrievalOutcome.noMatches);
      expect(reply.retrieval?.hits, isEmpty);
    });

    test('starts a fresh conversation when the context is full', () async {
      inference.contextLimitFailures = 1;
      final container = createContainer();

      await container.read(chatControllerProvider.notifier).send('Question');

      final reply = container.read(chatControllerProvider).messages.last;
      expect(reply.text, 'OK');
      expect(reply.historyWasReset, isTrue);
      expect(reply.isError, isFalse);
      expect(inference.closedSessions, 1);
      expect(inference.sentMessages, hasLength(2));
    });
  });
}
