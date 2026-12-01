import 'dart:convert';
import 'dart:io';

import 'package:flutter_edge_ai_rag/flutter_edge_ai_rag.dart';
import 'package:flutter_edge_ai_sqlite/flutter_edge_ai_sqlite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../core/constants/ai_config.dart';
import 'entities.dart';

/// Local storage for the knowledge base.
///
/// Two SQLite files live side by side:
/// - `knowledge.db` (package:sqlite3): documents and their chunks.
/// - `vectors.db` (flutter_edge_ai_sqlite): one embedding per chunk in a
///   sqlite-vec `vec0` table, searched with KNN inside SQLite.
///
/// Both use the chunk id (`<documentId>:<index>`) as the key.
class KnowledgeBaseDatabase {
  KnowledgeBaseDatabase._(this._db, this._vectors);

  static const _documentIdField = 'document_id';
  static const _schemaVersion = 2;

  /// Every column except `content`, which can be large.
  static const _documentColumns =
      'id, title, source_path, content_hash, size_bytes, status, '
      'chunk_count, error_message, created_at, updated_at';

  final Database _db;
  final RagIndex _vectors;

  static Future<KnowledgeBaseDatabase> open({
    required String directory,
    required EmbeddingProfile profile,
  }) async {
    await Directory(directory).create(recursive: true);

    final db = sqlite3.open(p.join(directory, 'knowledge.db'));
    db.execute('PRAGMA foreign_keys = ON;');
    _migrate(db);

    final rag = FlutterEdgeAiRag(
      providers: const [SqliteVectorStoreProvider()],
    );
    final RagIndex vectors;
    try {
      vectors = await rag.openVectors(
        spec: VectorStoreSpec(
          providerId: 'sqlite',
          location: p.join(directory, 'vectors.db'),
          filterSchema: FilterSchema(
            fields: [
              FilterField(name: _documentIdField, type: FilterFieldType.string),
            ],
          ),
        ),
        profile: profile,
      );
    } catch (_) {
      db.close();
      rethrow;
    }
    return KnowledgeBaseDatabase._(db, vectors);
  }

  /// Brings the schema up to [_schemaVersion], one version at a time.
  static void _migrate(Database db) {
    if (db.userVersion < 1) {
      db.execute('''
        CREATE TABLE documents (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          source_path TEXT,
          content_hash TEXT NOT NULL UNIQUE,
          size_bytes INTEGER NOT NULL,
          status TEXT NOT NULL,
          chunk_count INTEGER NOT NULL DEFAULT 0,
          error_message TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
        CREATE TABLE chunks (
          id TEXT PRIMARY KEY,
          document_id INTEGER NOT NULL
            REFERENCES documents(id) ON DELETE CASCADE,
          chunk_index INTEGER NOT NULL,
          content TEXT NOT NULL
        );
        CREATE INDEX chunks_by_document ON chunks(document_id);
      ''');
      db.userVersion = 1;
    }
    if (db.userVersion < 2) {
      // The original text, so a failed document can be indexed again.
      db.execute('ALTER TABLE documents ADD COLUMN content TEXT');
      db.userVersion = 2;
    }
    assert(db.userVersion == _schemaVersion);
  }

  // Documents

  Future<KnowledgeDocument> insertDocument({
    required String title,
    required String contentHash,
    required int sizeBytes,
    String? sourcePath,
    String? content,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      'INSERT INTO documents (title, source_path, content_hash, size_bytes, '
      'status, content, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [
        title,
        sourcePath,
        contentHash,
        sizeBytes,
        IndexingStatus.pending.name,
        content,
        now,
        now,
      ],
    );
    return (await getDocument(_db.lastInsertRowId))!;
  }

  Future<KnowledgeDocument?> getDocument(int id) async {
    final rows = _db.select(
      'SELECT $_documentColumns FROM documents WHERE id = ?',
      [id],
    );
    return rows.isEmpty ? null : _documentFromRow(rows.first);
  }

  /// The full text stored with the document, if any.
  Future<String?> getDocumentContent(int id) async {
    final rows = _db.select('SELECT content FROM documents WHERE id = ?', [id]);
    return rows.isEmpty ? null : rows.first['content'] as String?;
  }

  Future<KnowledgeDocument?> findDocumentByHash(String contentHash) async {
    final rows = _db.select(
      'SELECT $_documentColumns FROM documents WHERE content_hash = ?',
      [contentHash],
    );
    return rows.isEmpty ? null : _documentFromRow(rows.first);
  }

  Future<List<KnowledgeDocument>> listDocuments() async {
    final rows = _db.select(
      'SELECT $_documentColumns FROM documents ORDER BY created_at DESC',
    );
    return rows.map(_documentFromRow).toList();
  }

  Future<void> updateStatus(
    int documentId,
    IndexingStatus status, {
    String? errorMessage,
  }) async {
    _db.execute(
      'UPDATE documents SET status = ?, error_message = ?, updated_at = ? '
      'WHERE id = ?',
      [
        status.name,
        errorMessage,
        DateTime.now().millisecondsSinceEpoch,
        documentId,
      ],
    );
  }

  /// Removes a document, its chunks and their vectors.
  Future<void> deleteDocument(int documentId) async {
    await _removeVectors(documentId);
    _db.execute('DELETE FROM documents WHERE id = ?', [documentId]);
  }

  // Chunks and vectors

  /// Replaces the document's chunks and vectors with [chunks].
  Future<void> saveChunks(int documentId, List<EmbeddedChunk> chunks) async {
    await _removeVectors(documentId);
    try {
      for (final (index, chunk) in chunks.indexed) {
        await _vectors.addVector(
          id: DocumentChunk.idFor(documentId, index),
          embedding: chunk.embedding,
          content: chunk.text,
          metadata: jsonEncode({_documentIdField: '$documentId'}),
        );
      }
    } catch (_) {
      await _removeVectors(documentId);
      rethrow;
    }

    _db.execute('BEGIN');
    try {
      _db.execute('DELETE FROM chunks WHERE document_id = ?', [documentId]);
      for (final (index, chunk) in chunks.indexed) {
        _db.execute(
          'INSERT INTO chunks (id, document_id, chunk_index, content) '
          'VALUES (?, ?, ?, ?)',
          [
            DocumentChunk.idFor(documentId, index),
            documentId,
            index,
            chunk.text,
          ],
        );
      }
      _db.execute(
        'UPDATE documents SET chunk_count = ?, updated_at = ? WHERE id = ?',
        [chunks.length, DateTime.now().millisecondsSinceEpoch, documentId],
      );
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      await _removeVectors(documentId);
      rethrow;
    }
  }

  Future<List<DocumentChunk>> getChunks(int documentId) async {
    final rows = _db.select(
      'SELECT * FROM chunks WHERE document_id = ? ORDER BY chunk_index',
      [documentId],
    );
    return rows.map(_chunkFromRow).toList();
  }

  /// The [topK] chunks most similar to [queryEmbedding], most similar first.
  Future<List<SearchHit>> search(
    List<double> queryEmbedding, {
    int topK = 5,
    double threshold = 0,
  }) async {
    final results = await _vectors.searchVector(
      embedding: queryEmbedding,
      topK: topK,
      threshold: threshold,
    );
    if (results.isEmpty) return [];

    final placeholders = List.filled(results.length, '?').join(', ');
    final rows = _db.select(
      'SELECT chunks.*, documents.title AS document_title FROM chunks '
      'JOIN documents ON documents.id = chunks.document_id '
      'WHERE chunks.id IN ($placeholders)',
      results.map((r) => r.id).toList(),
    );
    final rowsById = {for (final row in rows) row['id'] as String: row};

    return [
      for (final result in results)
        if (rowsById[result.id] case final row?)
          SearchHit(
            chunk: _chunkFromRow(row),
            documentTitle: row['document_title'] as String,
            similarity: result.similarity,
          ),
    ];
  }

  Future<int> vectorCount() async => (await _vectors.stats()).documentCount;

  Future<void> close() async {
    await _vectors.dispose();
    _db.close();
  }

  Future<void> _removeVectors(int documentId) => _vectors.removeWhere(
    Filter(
      must: [FieldEquals(key: _documentIdField, value: '$documentId')],
    ),
  );

  KnowledgeDocument _documentFromRow(Row row) => KnowledgeDocument(
    id: row['id'] as int,
    title: row['title'] as String,
    sourcePath: row['source_path'] as String?,
    contentHash: row['content_hash'] as String,
    sizeBytes: row['size_bytes'] as int,
    status: IndexingStatus.values.byName(row['status'] as String),
    chunkCount: row['chunk_count'] as int,
    errorMessage: row['error_message'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
  );

  DocumentChunk _chunkFromRow(Row row) => DocumentChunk(
    id: row['id'] as String,
    documentId: row['document_id'] as int,
    index: row['chunk_index'] as int,
    text: row['content'] as String,
  );
}

final knowledgeBaseDatabaseProvider = FutureProvider<KnowledgeBaseDatabase>((
  ref,
) async {
  final supportDirectory = await getApplicationSupportDirectory();
  final database = await KnowledgeBaseDatabase.open(
    directory: p.join(supportDirectory.path, 'knowledge_base'),
    profile: AiConfig.embeddingProfile,
  );
  ref.onDispose(database.close);
  return database;
});
