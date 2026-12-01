import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/chat/chat_controller.dart';
import 'package:localmind/features/documents/documents_controller.dart';
import 'package:localmind/features/knowledge_base/knowledge_retriever.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/database/conversation_store.dart';
import 'package:localmind/services/database/entities.dart';
import 'package:localmind/services/database/knowledge_base_database.dart';
import 'package:localmind/services/embeddings/embedding_service.dart';
import 'package:localmind/services/storage/app_preferences.dart';
import 'package:path/path.dart' as p;

import 'helpers/fake_embedding_service.dart';
import 'helpers/fake_inference_service.dart';
import 'helpers/fake_knowledge_retriever.dart';
import 'helpers/test_app.dart';
import 'helpers/vector_store_setup.dart';

void main() {
  late Directory directory;

  setUpAll(useHostVec0Library);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('persistence_test');
  });

  tearDown(() => directory.delete(recursive: true));

  group('ConversationStore', () {
    late ConversationStore store;

    setUp(() async => store = await ConversationStore.open(directory.path));
    tearDown(() => store.close());

    test('saves messages with their sources', () async {
      final id = await store.createConversation('Offsite');
      await store.addMessages(id, [
        const StoredMessage(isUser: true, text: 'When?'),
        StoredMessage(
          isUser: false,
          text: 'On 14 March [1].',
          retrievalOutcome: 'grounded',
          sources: [hit('Plan', 'The offsite is on 14 March.')],
        ),
      ]);

      final messages = await store.getMessages(id);

      expect(messages.map((m) => m.text), ['When?', 'On 14 March [1].']);
      expect(messages.last.retrievalOutcome, 'grounded');
      expect(messages.last.sources.single.documentTitle, 'Plan');
      expect(messages.last.sources.single.similarity, 0.8);
    });

    test('lists the most recently used conversation first', () async {
      final older = await store.createConversation('Older');
      final newer = await store.createConversation('Newer');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await store.addMessages(older, [
        const StoredMessage(isUser: true, text: 'Back to this one'),
      ]);

      final titles = (await store.listConversations()).map((c) => c.id);

      expect(titles, [older, newer]);
    });

    test('deleting a conversation deletes its messages', () async {
      final id = await store.createConversation('Gone');
      await store.addMessages(id, [
        const StoredMessage(isUser: true, text: 'Hi'),
      ]);

      await store.deleteConversation(id);

      expect(await store.listConversations(), isEmpty);
      expect(await store.getMessages(id), isEmpty);
    });
  });

  group('ChatController persistence', () {
    late ConversationStore store;
    late FakeInferenceService inference;
    late AppPreferences preferences;

    setUp(() async {
      store = await ConversationStore.open(directory.path);
      inference = FakeInferenceService(installed: true, replyTokens: ['A']);
      preferences = await createTestPreferences();
    });
    tearDown(() => store.close());

    ProviderContainer createContainer() {
      final container = ProviderContainer(
        overrides: [
          appPreferencesProvider.overrideWithValue(preferences),
          inferenceServiceProvider.overrideWithValue(inference),
          embeddingServiceProvider.overrideWithValue(FakeEmbeddingService()),
          knowledgeRetrieverProvider.overrideWith(
            (ref) async => FakeKnowledgeRetriever(
              Retrieval(RetrievalOutcome.grounded, [hit('Plan', 'Text')]),
            ),
          ),
          conversationStoreProvider.overrideWith((ref) async => store),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('the first question creates a saved conversation', () async {
      final container = createContainer();

      await container
          .read(chatControllerProvider.notifier)
          .send('What is in the plan?');

      final conversations = await store.listConversations();
      expect(conversations.single.title, 'What is in the plan?');
      expect(
        container.read(chatControllerProvider).conversationId,
        conversations.single.id,
      );
      expect(await store.getMessages(conversations.single.id), hasLength(2));
    });

    test('a reopened conversation shows its messages and sources, and the '
        'model is told the earlier turns', () async {
      final first = createContainer();
      await first.read(chatControllerProvider.notifier).send('First question');
      final id = first.read(chatControllerProvider).conversationId!;

      final second = createContainer();
      final controller = second.read(chatControllerProvider.notifier);
      await controller.openConversation(id);

      final restored = second.read(chatControllerProvider).messages;
      expect(restored.map((m) => m.text), ['First question', 'A']);
      expect(restored.last.retrieval?.hits.single.documentTitle, 'Plan');

      await controller.send('Follow-up');

      expect(inference.replayedHistories.last, [
        (text: 'First question', isUser: true),
        (text: 'A', isUser: false),
      ]);
      expect(await store.getMessages(id), hasLength(4));
    });
  });

  group('importing files', () {
    late KnowledgeBaseDatabase database;
    late ProviderContainer container;

    setUp(() async {
      database = await KnowledgeBaseDatabase.open(
        directory: p.join(directory.path, 'kb'),
        profile: FakeEmbeddingService.profile,
      );
      container = ProviderContainer(
        overrides: [
          appPreferencesProvider.overrideWithValue(
            await createTestPreferences(),
          ),
          inferenceServiceProvider.overrideWithValue(FakeInferenceService()),
          embeddingServiceProvider.overrideWithValue(FakeEmbeddingService()),
          knowledgeBaseDatabaseProvider.overrideWith((ref) async => database),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    Future<XFile> file(String name, List<int> bytes) async {
      final path = p.join(directory.path, name);
      await File(path).writeAsBytes(bytes);
      return XFile(path);
    }

    test('imports text and Markdown and reports problems per file', () async {
      final files = [
        await file('meeting-notes.md', '# Notes\n\nShip on Friday.'.codeUnits),
        await file('todo.txt', 'Buy milk and eggs.'.codeUnits),
        await file('copy.txt', 'Buy milk and eggs.'.codeUnits),
        await file('report.pdf', [37, 80, 68, 70]),
        await file('latin1.txt', [0x63, 0x61, 0x66, 0xe9]),
      ];

      final summary = await container
          .read(documentsControllerProvider.notifier)
          .importFiles(files);

      expect(summary.added, ['meeting-notes.md', 'todo.txt']);
      expect(summary.duplicates, ['copy.txt']);
      expect(summary.failed.keys, ['report.pdf', 'latin1.txt']);
      expect(summary.failed['report.pdf'], contains('not supported'));
      expect(summary.failed['latin1.txt'], contains('UTF-8'));

      final documents = await database.listDocuments();
      expect(
        documents.map((d) => d.title),
        containsAll(['meeting-notes', 'todo']),
      );
      expect(
        documents.every((d) => d.status == IndexingStatus.indexed),
        isTrue,
      );
      expect(documents.first.sourcePath, isNotNull);
    });
  });
}
