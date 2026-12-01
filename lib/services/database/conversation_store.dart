import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'entities.dart';

class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// A chat message as saved on disk.
class StoredMessage {
  const StoredMessage({
    required this.isUser,
    required this.text,
    this.isError = false,
    this.retrievalOutcome,
    this.sources = const [],
    this.historyWasReset = false,
  });

  final bool isUser;
  final String text;
  final bool isError;

  /// Name of the answer's `RetrievalOutcome`, null for user messages.
  final String? retrievalOutcome;
  final List<SearchHit> sources;
  final bool historyWasReset;
}

/// Saved conversations, in `conversations.db` next to the knowledge base.
class ConversationStore {
  ConversationStore._(this._db);

  static const _schemaVersion = 1;

  final Database _db;

  static Future<ConversationStore> open(String directory) async {
    await Directory(directory).create(recursive: true);
    final db = sqlite3.open(p.join(directory, 'conversations.db'));
    db.execute('PRAGMA foreign_keys = ON;');
    if (db.userVersion < 1) {
      db.execute('''
        CREATE TABLE conversations (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
        CREATE TABLE messages (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          conversation_id INTEGER NOT NULL
            REFERENCES conversations(id) ON DELETE CASCADE,
          is_user INTEGER NOT NULL,
          content TEXT NOT NULL,
          is_error INTEGER NOT NULL DEFAULT 0,
          retrieval_outcome TEXT,
          sources TEXT,
          history_reset INTEGER NOT NULL DEFAULT 0
        );
        CREATE INDEX messages_by_conversation ON messages(conversation_id);
      ''');
      db.userVersion = _schemaVersion;
    }
    return ConversationStore._(db);
  }

  Future<int> createConversation(String title) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _db.execute(
      'INSERT INTO conversations (title, created_at, updated_at) '
      'VALUES (?, ?, ?)',
      [title, now, now],
    );
    return _db.lastInsertRowId;
  }

  /// Most recently used first.
  Future<List<Conversation>> listConversations() async {
    final rows = _db.select(
      'SELECT * FROM conversations ORDER BY updated_at DESC, id DESC',
    );
    return [
      for (final row in rows)
        Conversation(
          id: row['id'] as int,
          title: row['title'] as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at'] as int,
          ),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(
            row['updated_at'] as int,
          ),
        ),
    ];
  }

  Future<void> addMessages(
    int conversationId,
    List<StoredMessage> messages,
  ) async {
    _db.execute('BEGIN');
    try {
      for (final message in messages) {
        _db.execute(
          'INSERT INTO messages (conversation_id, is_user, content, is_error, '
          'retrieval_outcome, sources, history_reset) '
          'VALUES (?, ?, ?, ?, ?, ?, ?)',
          [
            conversationId,
            message.isUser ? 1 : 0,
            message.text,
            message.isError ? 1 : 0,
            message.retrievalOutcome,
            message.sources.isEmpty
                ? null
                : jsonEncode(message.sources.map(_hitToJson).toList()),
            message.historyWasReset ? 1 : 0,
          ],
        );
      }
      _db.execute('UPDATE conversations SET updated_at = ? WHERE id = ?', [
        DateTime.now().millisecondsSinceEpoch,
        conversationId,
      ]);
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  Future<List<StoredMessage>> getMessages(int conversationId) async {
    final rows = _db.select(
      'SELECT * FROM messages WHERE conversation_id = ? ORDER BY id',
      [conversationId],
    );
    return [
      for (final row in rows)
        StoredMessage(
          isUser: row['is_user'] == 1,
          text: row['content'] as String,
          isError: row['is_error'] == 1,
          retrievalOutcome: row['retrieval_outcome'] as String?,
          sources: switch (row['sources']) {
            final String json => [
              for (final item in jsonDecode(json) as List)
                _hitFromJson(item as Map<String, dynamic>),
            ],
            _ => const [],
          },
          historyWasReset: row['history_reset'] == 1,
        ),
    ];
  }

  Future<void> renameConversation(int id, String title) async {
    _db.execute('UPDATE conversations SET title = ? WHERE id = ?', [title, id]);
  }

  Future<void> deleteConversation(int id) async {
    _db.execute('DELETE FROM conversations WHERE id = ?', [id]);
  }

  Future<void> deleteAll() async {
    _db.execute('DELETE FROM conversations');
  }

  Future<void> close() async => _db.close();

  static Map<String, Object> _hitToJson(SearchHit hit) => {
    'chunkId': hit.chunk.id,
    'documentId': hit.chunk.documentId,
    'index': hit.chunk.index,
    'text': hit.chunk.text,
    'title': hit.documentTitle,
    'similarity': hit.similarity,
  };

  static SearchHit _hitFromJson(Map<String, dynamic> json) => SearchHit(
    chunk: DocumentChunk(
      id: json['chunkId'] as String,
      documentId: json['documentId'] as int,
      index: json['index'] as int,
      text: json['text'] as String,
    ),
    documentTitle: json['title'] as String,
    similarity: (json['similarity'] as num).toDouble(),
  );
}

final conversationStoreProvider = FutureProvider<ConversationStore>((
  ref,
) async {
  final supportDirectory = await getApplicationSupportDirectory();
  final store = await ConversationStore.open(supportDirectory.path);
  ref.onDispose(store.close);
  return store;
});

final conversationListProvider = FutureProvider<List<Conversation>>((
  ref,
) async {
  final store = await ref.watch(conversationStoreProvider.future);
  return store.listConversations();
});
