import 'dart:async';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/ai/speed_test.dart';

/// Shared behaviour of the fake model services: install, load and remove.
mixin FakeModelLifecycle {
  bool installed = false;
  bool loaded = false;
  Object? installError;
  Object? loadError;

  bool get isLoaded => loaded;

  PreferredBackend? get activeBackend => loaded ? PreferredBackend.cpu : null;

  int get downloadSizeBytes => 1000;

  Future<bool> isInstalled() async => installed;

  Future<void> install({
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

  Future<void> load() async {
    if (loadError != null) throw loadError!;
    loaded = true;
  }

  Future<void> unload() async => loaded = false;

  Future<void> uninstall() async {
    loaded = false;
    installed = false;
  }
}

class FakeInferenceService with FakeModelLifecycle implements InferenceService {
  FakeInferenceService({bool installed = false, this.replyTokens = const []}) {
    this.installed = installed;
  }

  List<String> replyTokens;

  /// Number of upcoming sends that fail as if the context window were full.
  int contextLimitFailures = 0;

  @override
  final int contextWindowTokens = 4096;

  @override
  final PreferredBackend preferredBackend = PreferredBackend.cpu;

  /// Tokens per second the fake speed test reports.
  double speedTestTokensPerSecond = 40;
  int speedTests = 0;

  @override
  Future<SpeedTestResult> runSpeedTest() async {
    speedTests++;
    return SpeedTestResult(
      backend: 'cpu',
      tokensPerSecond: speedTestTokensPerSecond,
      timeToFirstToken: const Duration(milliseconds: 300),
      cpuPercent: 100,
      measuredAt: DateTime(2026, 12, 1),
    );
  }

  final sentMessages = <String>[];
  final openedInstructions = <String?>[];
  final replayedHistories = <List<ChatTurn>>[];
  int closedSessions = 0;

  @override
  String get displayName => 'Fake chat model';

  @override
  String get fileName => 'fake-chat.litertlm';

  @override
  Future<ChatSession> openChat({
    String? systemInstruction,
    List<ChatTurn> history = const [],
  }) async {
    openedInstructions.add(systemInstruction);
    replayedHistories.add(history);
    return _FakeChatSession(this);
  }
}

class _FakeChatSession implements ChatSession {
  _FakeChatSession(this._service);

  final FakeInferenceService _service;

  @override
  Stream<String> send(String message) async* {
    _service.sentMessages.add(message);
    if (_service.contextLimitFailures > 0) {
      _service.contextLimitFailures--;
      throw const ContextLimitException('Context window is full');
    }
    for (final token in _service.replyTokens) {
      await Future<void>.delayed(Duration.zero);
      yield token;
    }
  }

  /// One token per word: enough to test context accounting.
  @override
  Future<int> countTokens(String text) async =>
      text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  @override
  Future<void> stop() async {}

  @override
  Future<void> close() async => _service.closedSessions++;
}
