import 'dart:io';

import 'package:flutter_edge_ai_rag/flutter_edge_ai_rag.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/services/database/entities.dart';
import 'package:localmind/services/database/knowledge_base_database.dart';
import 'package:sqlite3/sqlite3.dart';

import 'helpers/vector_store_setup.dart';

final testProfile = EmbeddingProfile(id: 'test-vectors-v1', dimension: 4);

/// Deterministic 4-dimensional vectors: each topic points along one axis.
const cooking = [1.0, 0.0, 0.0, 0.0];
const flutter = [0.0, 1.0, 0.0, 0.0];
const travel = [0.0, 0.0, 1.0, 0.0];
const flutterAndCooking = [0.7, 0.7, 0.0, 0.0];

void main() {
  late Directory directory;
  late KnowledgeBaseDatabase database;

  setUpAll(useHostVec0Library);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('knowledge_base_test');
    database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: testProfile,
    );
  });

  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  Future<KnowledgeDocument> addDocument(
    String title,
    List<EmbeddedChunk> chunks,
  ) async {
    final document = await database.insertDocument(
      title: title,
      contentHash: 'hash-$title',
      sizeBytes: 100,
    );
    await database.saveChunks(document.id, chunks);
    return document;
  }

  test('inserts and retrieves documents', () async {
    final document = await database.insertDocument(
      title: 'Recipes',
      contentHash: 'abc',
      sizeBytes: 42,
      sourcePath: '/notes/recipes.md',
    );

    expect(document.status, IndexingStatus.pending);
    expect((await database.getDocument(document.id))?.title, 'Recipes');
    expect((await database.findDocumentByHash('abc'))?.id, document.id);
    expect(await database.listDocuments(), hasLength(1));
  });

  test('rejects a second document with the same content', () async {
    await database.insertDocument(title: 'A', contentHash: 'x', sizeBytes: 1);

    expect(
      () => database.insertDocument(title: 'B', contentHash: 'x', sizeBytes: 1),
      throwsA(isA<SqliteException>()),
    );
  });

  test('updates the indexing status', () async {
    final document = await addDocument('Recipes', []);

    await database.updateStatus(
      document.id,
      IndexingStatus.failed,
      errorMessage: 'Unreadable file',
    );

    final updated = await database.getDocument(document.id);
    expect(updated?.status, IndexingStatus.failed);
    expect(updated?.errorMessage, 'Unreadable file');
  });

  test('stores chunks with their vectors', () async {
    final document = await addDocument('Recipes', [
      const EmbeddedChunk(text: 'Pasta', embedding: cooking),
      const EmbeddedChunk(text: 'Soup', embedding: cooking),
    ]);

    final chunks = await database.getChunks(document.id);
    expect(chunks.map((c) => c.text), ['Pasta', 'Soup']);
    expect(chunks.first.id, '${document.id}:0');
    expect((await database.getDocument(document.id))?.chunkCount, 2);
    expect(await database.vectorCount(), 2);
  });

  test('finds the most similar chunks first', () async {
    await addDocument('Recipes', [
      const EmbeddedChunk(text: 'Pasta', embedding: cooking),
    ]);
    await addDocument('Flutter notes', [
      const EmbeddedChunk(text: 'Widgets', embedding: flutter),
    ]);
    await addDocument('Trips', [
      const EmbeddedChunk(text: 'Lisbon', embedding: travel),
    ]);

    final hits = await database.search(flutterAndCooking, topK: 2);

    expect(
      hits.map((h) => h.chunk.text),
      unorderedEquals(['Pasta', 'Widgets']),
    );
    expect(hits.first.similarity, closeTo(0.707, 0.01));
    expect(hits.first.similarity, greaterThanOrEqualTo(hits.last.similarity));

    final exact = await database.search(travel, topK: 1);
    expect(exact.single.chunk.text, 'Lisbon');
    expect(exact.single.documentTitle, 'Trips');
    expect(exact.single.similarity, closeTo(1, 0.0001));
  });

  test('a similarity threshold filters weak matches', () async {
    await addDocument('Recipes', [
      const EmbeddedChunk(text: 'Pasta', embedding: cooking),
    ]);

    expect(await database.search(travel, threshold: 0.5), isEmpty);
  });

  test('deleting a document removes its chunks and vectors', () async {
    final recipes = await addDocument('Recipes', [
      const EmbeddedChunk(text: 'Pasta', embedding: cooking),
    ]);
    await addDocument('Trips', [
      const EmbeddedChunk(text: 'Lisbon', embedding: travel),
    ]);

    await database.deleteDocument(recipes.id);

    expect(await database.getDocument(recipes.id), isNull);
    expect(await database.getChunks(recipes.id), isEmpty);
    expect(await database.vectorCount(), 1);
    final hits = await database.search(cooking);
    expect(hits.map((h) => h.chunk.text), isNot(contains('Pasta')));
  });

  test('saving chunks again replaces the old ones', () async {
    final document = await addDocument('Recipes', [
      const EmbeddedChunk(text: 'Old', embedding: cooking),
      const EmbeddedChunk(text: 'Older', embedding: cooking),
    ]);

    await database.saveChunks(document.id, [
      const EmbeddedChunk(text: 'New', embedding: travel),
    ]);

    expect((await database.getChunks(document.id)).single.text, 'New');
    expect(await database.vectorCount(), 1);
  });

  test('data survives reopening the database', () async {
    await addDocument('Recipes', [
      const EmbeddedChunk(text: 'Pasta', embedding: cooking),
    ]);
    await database.close();

    database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: testProfile,
    );

    expect(await database.listDocuments(), hasLength(1));
    expect((await database.search(cooking)).single.chunk.text, 'Pasta');
  });

  test('refuses vectors from a different embedding model', () async {
    await addDocument('Recipes', [
      const EmbeddedChunk(text: 'Pasta', embedding: cooking),
    ]);
    await database.close();

    await expectLater(
      KnowledgeBaseDatabase.open(
        directory: directory.path,
        profile: EmbeddingProfile(id: 'another-model', dimension: 4),
      ),
      throwsA(anything),
    );

    database = await KnowledgeBaseDatabase.open(
      directory: directory.path,
      profile: testProfile,
    );
  });
}
