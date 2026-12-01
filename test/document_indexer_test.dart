import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/knowledge_base/document_indexer.dart';
import 'package:localmind/services/database/entities.dart';
import 'package:localmind/services/database/knowledge_base_database.dart';

import 'helpers/fake_embedding_service.dart';
import 'helpers/vector_store_setup.dart';

const pastaNote = '''
Cooking pasta. Bring a large pot of salted water to a boil. Add the pasta and
stir. Cook until al dente, then drain and toss with the sauce.
''';

const flutterNote = '''
Flutter widgets. Everything in Flutter is a widget. Stateless widgets describe
part of the interface; stateful widgets keep state that changes over time.
''';

void main() {
  late Directory directory;
  late KnowledgeBaseDatabase database;
  late FakeEmbeddingService embeddings;
  late DocumentIndexer indexer;

  setUpAll(useHostVec0Library);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('indexer_test');
    database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: FakeEmbeddingService.profile,
    );
    embeddings = FakeEmbeddingService();
    indexer = DocumentIndexer(database, embeddings);
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  test('indexes a document into searchable passages', () async {
    final progress = <double>[];

    final result = await indexer.addDocument(
      title: 'Pasta',
      text: pastaNote,
      onProgress: (_, fraction) => progress.add(fraction),
    );

    expect(result.isDuplicate, isFalse);
    expect(result.document.status, IndexingStatus.indexed);
    expect(result.document.chunkCount, greaterThan(0));
    expect(progress.first, 0);
    expect(progress.last, 1);
    expect(await database.vectorCount(), result.document.chunkCount);
  });

  test('search finds the passage that matches the query', () async {
    await indexer.addDocument(title: 'Pasta', text: pastaNote);
    await indexer.addDocument(title: 'Flutter', text: flutterNote);

    final query = await embeddings.embedQuery('stateful widgets in Flutter');
    final hits = await database.search(query, topK: 1);

    expect(hits.single.documentTitle, 'Flutter');
  });

  test('long documents are split into several passages', () async {
    final longText = List.filled(
      80,
      pastaNote,
    ).indexed.map((e) => 'Step ${e.$1}. ${e.$2}').join('\n\n');

    final result = await indexer.addDocument(title: 'Long', text: longText);

    expect(result.document.chunkCount, greaterThan(10));
    expect(embeddings.embedCalls, greaterThan(1));
  });

  test('identical text is reported as a duplicate', () async {
    final first = await indexer.addDocument(title: 'Pasta', text: pastaNote);

    final second = await indexer.addDocument(
      title: 'Pasta again',
      text: '  $pastaNote  ',
    );

    expect(second.isDuplicate, isTrue);
    expect(second.document.id, first.document.id);
    expect(await database.listDocuments(), hasLength(1));
  });

  test('a failure is recorded and can be retried', () async {
    embeddings.failOn = 'al dente';

    final failed = await indexer.addDocument(title: 'Pasta', text: pastaNote);

    expect(failed.document.status, IndexingStatus.failed);
    expect(failed.document.errorMessage, contains('Embedding failed'));
    expect(await database.vectorCount(), 0);

    embeddings.failOn = null;
    final retried = await indexer.reindex(failed.document.id);

    expect(retried.status, IndexingStatus.indexed);
    expect(retried.errorMessage, isNull);
    expect(await database.vectorCount(), retried.chunkCount);
  });

  test('adding the same text after a failure indexes it again', () async {
    embeddings.failOn = 'al dente';
    await indexer.addDocument(title: 'Pasta', text: pastaNote);
    embeddings.failOn = null;

    final result = await indexer.addDocument(title: 'Pasta', text: pastaNote);

    expect(result.isDuplicate, isFalse);
    expect(result.document.status, IndexingStatus.indexed);
    expect(await database.listDocuments(), hasLength(1));
  });

  test('empty text is rejected', () async {
    expect(
      () => indexer.addDocument(title: 'Empty', text: '   '),
      throwsA(isA<EmptyDocumentException>()),
    );
  });
}
