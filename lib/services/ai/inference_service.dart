import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';
import 'local_model_service.dart';

/// Gemma, the conversational model. The only class that runs text generation.
class InferenceService implements LocalModelService {
  InferenceModel? _model;

  /// Registers the LiteRT-LM engine for both chat and embeddings. Call once
  /// before anything else.
  static Future<void> initialize() => FlutterEdgeAi.initialize(
    inferenceEngines: const [LiteRtLmEngine()],
    embeddingBackends: const [LiteRtEmbeddingBackend()],
  );

  @override
  String get displayName => AiConfig.chatModelName;

  @override
  String get fileName => AiConfig.chatModel.file.installFilename;

  @override
  int get downloadSizeBytes => AiConfig.chatModel.file.sizeBytes;

  @override
  bool get isLoaded => _model != null && !_model!.isClosed;

  @override
  PreferredBackend? get activeBackend => _model?.activeBackend;

  @override
  Future<bool> isInstalled() => FlutterEdgeAi.isModelInstalled(fileName);

  @override
  Future<void> install({
    required void Function(int percent) onProgress,
    CancelToken? cancelToken,
  }) async {
    var builder = FlutterEdgeAi.installModelFromCatalog(AiConfig.chatModel)
        .withProgress(onProgress);
    if (cancelToken != null) builder = builder.withCancelToken(cancelToken);
    await builder.install();
  }

  @override
  Future<void> load() => _activeModel();

  Future<InferenceModel> _activeModel() async {
    if (isLoaded) return _model!;
    return _model = await FlutterEdgeAi.getActiveModel(
      defaults: AiConfig.chatModel.runtimeDefaults,
      maxTokens: AiConfig.contextWindowTokens,
      preferredBackend: AiConfig.preferredBackend,
      supportImage: false,
      supportAudio: false,
    );
  }

  /// Opens a conversation. [history] (oldest first) is replayed into the
  /// model so that a saved conversation can continue where it left off.
  /// Disk space used by every model file the engine manages.
  static Future<int> modelStorageBytes() async =>
      (await FlutterEdgeAi.getStorageInfo()).totalSizeBytes;

  Future<ChatSession> openChat({
    String? systemInstruction,
    List<ChatTurn> history = const [],
  }) async {
    final model = await _activeModel();
    final chat = await model.openChat(
      systemInstruction: systemInstruction ?? AiConfig.systemInstruction,
      maxOutputTokens: AiConfig.maxOutputTokens,
    );
    if (history.isNotEmpty) {
      await chat.clearHistory(
        replayHistory: [
          for (final turn in history)
            Message.text(text: turn.text, isUser: turn.isUser),
        ],
      );
    }
    return _EdgeAiChatSession(chat);
  }

  @override
  Future<void> unload() async {
    final model = _model;
    _model = null;
    await model?.close();
  }

  @override
  Future<void> uninstall() async {
    _model = null;
    await FlutterEdgeAi.uninstallModel(fileName);
  }
}

typedef ChatTurn = ({String text, bool isUser});

/// A multi-turn conversation with the model. The model keeps the history.
abstract interface class ChatSession {
  /// Sends a user message and streams the reply token by token.
  Stream<String> send(String message);

  Future<void> stop();

  Future<void> close();
}

class _EdgeAiChatSession implements ChatSession {
  _EdgeAiChatSession(this._chat);

  final InferenceChat _chat;

  @override
  Stream<String> send(String message) async* {
    await _chat.addQueryChunk(Message.text(text: message, isUser: true));
    await for (final response in _chat.generateChatResponseAsync()) {
      if (response is TextResponse) yield response.token;
    }
  }

  @override
  Future<void> stop() => _chat.stopGeneration();

  @override
  Future<void> close() => _chat.close();
}

final inferenceServiceProvider = Provider<InferenceService>((ref) {
  final service = InferenceService();
  ref.onDispose(service.unload);
  return service;
});
