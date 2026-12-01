import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';
import '../ai/local_model_service.dart';

/// EmbeddingGemma, the model that turns text into vectors. Runs separately
/// from the Gemma chat model and never generates text.
class EmbeddingService implements LocalModelService {
  EmbeddingModel? _embedder;

  @override
  String get displayName => AiConfig.embeddingModelName;

  @override
  String get fileName => AiConfig.embeddingModel.model.installFilename;

  @override
  int get downloadSizeBytes => AiConfig.embeddingModel.model.sizeBytes;

  @override
  bool get isLoaded => _embedder != null && !_embedder!.isClosed;

  @override
  PreferredBackend? get activeBackend => _embedder?.activeBackend;

  /// Longest input, in tokens, including the task prefix.
  int get maxInputTokens => AiConfig.embeddingModel.maxInputTokens;

  @override
  Future<bool> isInstalled() async =>
      FlutterEdgeAi.activeEmbedderSpec != null &&
      await FlutterEdgeAi.isModelInstalled(fileName);

  @override
  Future<void> install({
    required void Function(int percent) onProgress,
    CancelToken? cancelToken,
  }) async {
    var builder = FlutterEdgeAi.installEmbedder()
        .fromCatalog(AiConfig.embeddingModel)
        .withProgress(onProgress);
    if (cancelToken != null) builder = builder.withCancelToken(cancelToken);
    await builder.install();
  }

  @override
  Future<void> load() => _activeEmbedder();

  Future<EmbeddingModel> _activeEmbedder() async {
    if (isLoaded) return _embedder!;
    return _embedder = await FlutterEdgeAi.getActiveEmbedder(
      defaults: AiConfig.embeddingModel.runtimeDefaults,
    );
  }

  /// Vectors for document passages, in input order.
  Future<List<List<double>>> embedDocuments(
    List<String> passages, {
    CancelToken? cancelToken,
  }) async {
    final embedder = await _activeEmbedder();
    return embedder.embedAll(
      [for (final passage in passages) EmbeddingInput.text(passage)],
      taskType: TaskType.retrievalDocument,
      cancelToken: cancelToken,
    );
  }

  /// Vector for a search query. Queries and documents get different task
  /// prefixes so that a question lands near the passages that answer it.
  Future<List<double>> embedQuery(String query) async {
    final embedder = await _activeEmbedder();
    return embedder.embed(
      EmbeddingInput.text(query),
      taskType: TaskType.retrievalQuery,
    );
  }

  @override
  Future<void> unload() async {
    final embedder = _embedder;
    _embedder = null;
    await embedder?.close();
  }

  @override
  Future<void> uninstall() async {
    _embedder = null;
    await FlutterEdgeAi.uninstallEmbedder();
  }
}

final embeddingServiceProvider = Provider<EmbeddingService>((ref) {
  final service = EmbeddingService();
  ref.onDispose(service.unload);
  return service;
});
