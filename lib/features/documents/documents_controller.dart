import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/constants/knowledge_base_config.dart';
import '../../core/errors/error_messages.dart';
import '../../core/utils/format_bytes.dart';

import '../../services/database/entities.dart';
import '../../services/database/knowledge_base_database.dart';
import '../knowledge_base/document_indexer.dart';
import '../model_management/model_controller.dart';

class EmbeddingModelNotReadyException implements Exception {
  const EmbeddingModelNotReadyException();

  @override
  String toString() =>
      'The embedding model is not ready. Install it on the Settings page.';
}

/// What happened to each file of an import.
class ImportSummary {
  const ImportSummary({
    this.added = const [],
    this.duplicates = const [],
    this.failed = const {},
  });

  final List<String> added;
  final List<String> duplicates;

  /// File name → reason.
  final Map<String, String> failed;
}

/// The documents in the knowledge base, newest first.
class DocumentsController extends AsyncNotifier<List<KnowledgeDocument>> {
  @override
  Future<List<KnowledgeDocument>> build() async {
    final database = await ref.watch(knowledgeBaseDatabaseProvider.future);
    return database.listDocuments();
  }

  /// Indexes [text] as a new document. Indexing failures are recorded on the
  /// document; only a missing embedding model or empty text throw.
  Future<IndexResult> addText({
    required String title,
    required String text,
    String? sourcePath,
  }) async {
    await _ensureEmbeddingModel();
    final indexer = await ref.read(documentIndexerProvider.future);
    final result = await indexer.addDocument(
      title: title,
      text: text,
      sourcePath: sourcePath,
      onProgress: _reportProgress,
    );
    await _finish(result.document.id);
    return result;
  }

  /// Imports text and Markdown files one by one. A file that cannot be read
  /// or indexed is reported in the summary and does not stop the others.
  Future<ImportSummary> importFiles(List<XFile> files) async {
    await _ensureEmbeddingModel();
    final added = <String>[];
    final duplicates = <String>[];
    final failed = <String, String>{};

    for (final file in files) {
      final name = file.name;
      try {
        final text = await _readText(file);
        final result = await addText(
          title: p.basenameWithoutExtension(name),
          text: text,
          sourcePath: file.path,
        );
        if (result.isDuplicate) {
          duplicates.add(name);
        } else if (result.document.errorMessage case final error?) {
          failed[name] = error;
        } else {
          added.add(name);
        }
      } catch (error) {
        failed[name] = describeError(error);
      }
    }
    return ImportSummary(added: added, duplicates: duplicates, failed: failed);
  }

  Future<String> _readText(XFile file) async {
    final extension = p.extension(file.name).replaceFirst('.', '');
    if (!KnowledgeBaseConfig.importExtensions.contains(
      extension.toLowerCase(),
    )) {
      throw FormatException('.$extension files are not supported.');
    }
    final size = await file.length();
    if (size > KnowledgeBaseConfig.maxImportBytes) {
      throw FormatException(
        'The file is ${formatBytes(size)}; the limit is '
        '${formatBytes(KnowledgeBaseConfig.maxImportBytes)}.',
      );
    }
    try {
      return utf8.decode(await file.readAsBytes());
    } on FormatException {
      throw const FormatException('The file is not UTF-8 text.');
    }
  }

  Future<void> retry(int documentId) async {
    await _ensureEmbeddingModel();
    final indexer = await ref.read(documentIndexerProvider.future);
    await indexer.reindex(documentId, onProgress: _reportProgress);
    await _finish(documentId);
  }

  Future<void> delete(int documentId) async {
    final database = await ref.read(knowledgeBaseDatabaseProvider.future);
    await database.deleteDocument(documentId);
    await _reload();
  }

  Future<void> _ensureEmbeddingModel() async {
    final ready = await ref
        .read(modelControllerProvider(ModelKind.embedding).notifier)
        .ensureReady();
    if (!ready) throw const EmbeddingModelNotReadyException();
  }

  void _reportProgress(KnowledgeDocument document, double fraction) {
    final progress = ref.read(indexingProgressProvider.notifier);
    final isNew = !progress.state.containsKey(document.id);
    progress.update(document.id, fraction);
    if (isNew) _reload();
  }

  Future<void> _finish(int documentId) async {
    ref.read(indexingProgressProvider.notifier).remove(documentId);
    await _reload();
  }

  Future<void> _reload() async {
    final database = await ref.read(knowledgeBaseDatabaseProvider.future);
    final documents = await database.listDocuments();
    if (ref.mounted) state = AsyncData(documents);
  }
}

final documentsControllerProvider =
    AsyncNotifierProvider<DocumentsController, List<KnowledgeDocument>>(
      DocumentsController.new,
    );

/// Fraction of passages embedded, for documents being indexed right now.
class IndexingProgressNotifier extends Notifier<Map<int, double>> {
  @override
  Map<int, double> build() => const {};

  void update(int documentId, double fraction) =>
      state = {...state, documentId: fraction};

  void remove(int documentId) => state = {...state}..remove(documentId);
}

final indexingProgressProvider =
    NotifierProvider<IndexingProgressNotifier, Map<int, double>>(
      IndexingProgressNotifier.new,
    );
