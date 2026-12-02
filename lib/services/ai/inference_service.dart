import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';
import '../device/process_usage.dart';
import 'local_model_service.dart';
import 'speed_test.dart';

/// Gemma, the conversational model. The only class that runs text generation.
class InferenceService implements LocalModelService {
  InferenceService({
    this.contextWindowTokens = AiConfig.defaultContextWindowTokens,
    this.preferredBackend = AiConfig.preferredBackend,
  });

  /// Context window the model is loaded with; see
  /// [AiConfig.contextWindowFor].
  final int contextWindowTokens;
  final PreferredBackend preferredBackend;

  InferenceModel? _model;

  /// Registers the LiteRT-LM engine for both chat and embeddings. Call once
  /// before anything else.
  static Future<void> initialize() => FlutterEdgeAi.initialize(
    inferenceEngines: const [LiteRtLmEngine()],
    embeddingBackends: const [LiteRtEmbeddingBackend()],
  );

  /// Disk space used by every model file the engine manages.
  static Future<int> modelStorageBytes() async =>
      (await FlutterEdgeAi.getStorageInfo()).totalSizeBytes;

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
      maxTokens: contextWindowTokens,
      preferredBackend: preferredBackend,
      supportImage: false,
      supportAudio: false,
    );
  }

  /// Opens a conversation. [history] (oldest first) is replayed into the
  /// model so that a saved conversation can continue where it left off.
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

  /// Generates a short answer and measures speed and CPU usage.
  Future<SpeedTestResult> runSpeedTest() async {
    final model = await _activeModel();
    final chat = await model.openChat(
      maxOutputTokens: AiConfig.speedTestMaxTokens,
    );
    try {
      final cpuStart = processCpuTime();
      final watch = Stopwatch()..start();
      Duration? firstToken;
      final output = StringBuffer();
      await chat.addQueryChunk(
        Message.text(text: AiConfig.speedTestPrompt, isUser: true),
      );
      await for (final response in chat.generateChatResponseAsync()) {
        if (response is! TextResponse) continue;
        firstToken ??= watch.elapsed;
        output.write(response.token);
      }
      watch.stop();
      final tokens = await chat.session.sizeInTokens(output.toString());
      final decoding = watch.elapsed - (firstToken ?? Duration.zero);
      return SpeedTestResult(
        backend: (model.activeBackend ?? preferredBackend).name,
        tokensPerSecond: decoding.inMicroseconds == 0
            ? 0
            : tokens /
                  (decoding.inMicroseconds / Duration.microsecondsPerSecond),
        timeToFirstToken: firstToken ?? watch.elapsed,
        cpuPercent: cpuPercentSince(cpuStart, watch.elapsed),
        measuredAt: DateTime.now(),
      );
    } finally {
      await chat.close();
    }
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

  /// How many tokens [text] takes in this model's context window.
  Future<int> countTokens(String text);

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
  Future<int> countTokens(String text) => _chat.session.sizeInTokens(text);

  @override
  Future<void> stop() => _chat.stopGeneration();

  @override
  Future<void> close() => _chat.close();
}

/// Set in `main()` from the computer's memory; see
/// [AiConfig.contextWindowFor].
final contextWindowProvider = Provider<int>(
  (ref) => AiConfig.defaultContextWindowTokens,
);

final inferenceServiceProvider = Provider<InferenceService>((ref) {
  final service = InferenceService(
    contextWindowTokens: ref.watch(contextWindowProvider),
  );
  ref.onDispose(service.unload);
  return service;
});
