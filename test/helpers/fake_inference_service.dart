import 'dart:async';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:localmind/services/ai/inference_service.dart';

class FakeInferenceService implements InferenceService {
  FakeInferenceService({this.installed = false, this.replyTokens = const []});

  bool installed;
  bool loaded = false;
  List<String> replyTokens;
  Object? installError;
  Object? loadError;
  final sentMessages = <String>[];
  final openedInstructions = <String?>[];
  int closedSessions = 0;

  @override
  bool get isModelLoaded => loaded;

  @override
  PreferredBackend? get activeBackend => loaded ? PreferredBackend.cpu : null;

  @override
  Future<bool> isModelInstalled() async => installed;

  @override
  Future<void> installModel({
    required void Function(int percent) onProgress,
    CancelToken? cancelToken,
  }) async {
    onProgress(50);
    if (cancelToken?.isCancelled ?? false) {
      throw const DownloadException(DownloadError.canceled());
    }
    if (installError != null) throw installError!;
    onProgress(100);
    installed = true;
  }

  @override
  Future<void> loadModel() async {
    if (loadError != null) throw loadError!;
    loaded = true;
  }

  @override
  Future<ChatSession> openChat({String? systemInstruction}) async {
    openedInstructions.add(systemInstruction);
    return _FakeChatSession(this);
  }

  @override
  Future<void> unloadModel() async => loaded = false;

  @override
  Future<void> uninstallModel() async {
    loaded = false;
    installed = false;
  }
}

class _FakeChatSession implements ChatSession {
  _FakeChatSession(this._service);

  final FakeInferenceService _service;

  @override
  Stream<String> send(String message) async* {
    _service.sentMessages.add(message);
    for (final token in _service.replyTokens) {
      await Future<void>.delayed(Duration.zero);
      yield token;
    }
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> close() async => _service.closedSessions++;
}
