import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/ai_config.dart';

/// Thin wrapper around the Flutter Edge AI API for the Gemma chat model.
///
/// Keeping every `FlutterEdgeAi` call in one class makes the rest of the app
/// independent of the inference engine and easy to test with a fake.
class InferenceService {
  InferenceModel? _model;

  /// Registers the LiteRT-LM engine. Call once before anything else.
  static Future<void> initialize() =>
      FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()]);

  bool get isModelLoaded => _model != null && !_model!.isClosed;

  PreferredBackend? get activeBackend => _model?.activeBackend;

  Future<bool> isModelInstalled() =>
      FlutterEdgeAi.isModelInstalled(AiConfig.chatModelFileName);

  /// Downloads the model, verifies its checksum and makes it the active model.
  Future<void> installModel({
    required void Function(int percent) onProgress,
    CancelToken? cancelToken,
  }) async {
    var builder = FlutterEdgeAi.installModelFromCatalog(AiConfig.chatModel)
        .withProgress(onProgress);
    if (cancelToken != null) builder = builder.withCancelToken(cancelToken);
    await builder.install();
  }

  /// Loads the installed model into memory. Safe to call more than once.
  Future<void> loadModel() => _activeModel();

  Future<InferenceModel> _activeModel() async {
    if (isModelLoaded) return _model!;
    return _model = await FlutterEdgeAi.getActiveModel(
      defaults: AiConfig.chatModel.runtimeDefaults,
      maxTokens: AiConfig.contextWindowTokens,
      preferredBackend: AiConfig.preferredBackend,
      supportImage: false,
      supportAudio: false,
    );
  }

  Future<ChatSession> openChat({String? systemInstruction}) async {
    final model = await _activeModel();
    final chat = await model.openChat(
      systemInstruction: systemInstruction ?? AiConfig.systemInstruction,
      maxOutputTokens: AiConfig.maxOutputTokens,
    );
    return _EdgeAiChatSession(chat);
  }

  Future<void> unloadModel() async {
    final model = _model;
    _model = null;
    await model?.close();
  }

  Future<void> uninstallModel() async {
    _model = null;
    await FlutterEdgeAi.uninstallModel(AiConfig.chatModelFileName);
  }
}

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
  ref.onDispose(service.unloadModel);
  return service;
});
