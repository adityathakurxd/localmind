import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/core/constants/ai_config.dart';
import 'package:localmind/features/chat/chat_controller.dart';
import 'package:localmind/features/knowledge_base/knowledge_retriever.dart';
import 'package:localmind/features/knowledge_base/rag_prompt.dart';
import 'package:localmind/features/model_management/performance_controller.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/ai/speed_test.dart';
import 'package:localmind/services/device/process_usage.dart';
import 'package:localmind/services/embeddings/embedding_service.dart';
import 'package:localmind/services/storage/app_preferences.dart';

import 'helpers/fake_embedding_service.dart';
import 'helpers/fake_inference_service.dart';
import 'helpers/fake_knowledge_retriever.dart';
import 'helpers/test_app.dart';

int words(String text) =>
    text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

void main() {
  group('context window', () {
    test('machines with 16 GB or more get the larger window', () {
      expect(AiConfig.contextWindowFor(16 * gib), 8192);
      expect(AiConfig.contextWindowFor(32 * gib), 8192);
      expect(AiConfig.contextWindowFor(8 * gib), 4096);
      expect(AiConfig.contextWindowFor(null), 4096);
    });
  });

  group('SpeedTestResult', () {
    SpeedTestResult result(double tokensPerSecond) => SpeedTestResult(
      backend: 'gpu',
      tokensPerSecond: tokensPerSecond,
      timeToFirstToken: const Duration(milliseconds: 250),
      cpuPercent: 104,
      measuredAt: DateTime(2026, 12, 3),
    );

    test('rates the measured speed', () {
      expect(result(48).rating, SpeedRating.fast);
      expect(result(9).rating, SpeedRating.usable);
      expect(result(2).rating, SpeedRating.slow);
    });

    test('survives a round trip through JSON', () {
      final restored = SpeedTestResult.fromJson(result(31.5).toJson());

      expect(restored.tokensPerSecond, 31.5);
      expect(restored.timeToFirstToken, const Duration(milliseconds: 250));
      expect(restored.cpuPercent, 104);
      expect(restored.backend, 'gpu');
    });
  });

  test(
    'CPU time is read from the operating system',
    skip: Platform.isWindows
        ? 'CPU time is read with getrusage on macOS and Linux only.'
        : false,
    () {
      final start = processCpuTime();
      final watch = Stopwatch()..start();
      var sum = 0;
      while (watch.elapsedMilliseconds < 150) {
        sum += watch.elapsedMicroseconds % 7;
      }
      final percent = cpuPercentSince(start, watch.elapsed);

      expect(sum, greaterThan(0));
      expect(start, isNotNull);
      expect(percent, greaterThan(50));
    },
  );

  group('ChatController context handling', () {
    late FakeInferenceService inference;
    late AppPreferences preferences;
    final instructionTokens = words(ragSystemInstruction);

    setUp(() async {
      inference = FakeInferenceService(
        installed: true,
        replyTokens: ['one ', 'two ', 'three'],
      );
      preferences = await createTestPreferences();
    });

    ProviderContainer createContainer({required int contextWindow}) {
      final container = ProviderContainer(
        overrides: [
          appPreferencesProvider.overrideWithValue(preferences),
          inferenceServiceProvider.overrideWithValue(inference),
          embeddingServiceProvider.overrideWithValue(FakeEmbeddingService()),
          knowledgeRetrieverProvider.overrideWith(
            (ref) async => FakeKnowledgeRetriever(),
          ),
          contextWindowProvider.overrideWithValue(contextWindow),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('counts instructions, question and answer', () async {
      final container = createContainer(contextWindow: 8192);

      await container
          .read(chatControllerProvider.notifier)
          .send('How are you today?');

      final chat = container.read(chatControllerProvider);
      expect(chat.contextTokens, instructionTokens + 4 + 3);
      expect(chat.lastAnswer?.tokens, 3);
    });

    test('refuses a message that can never fit, before sending it', () async {
      final container = createContainer(
        contextWindow: instructionTokens + AiConfig.reservedPrefillTokens + 10,
      );

      await container
          .read(chatControllerProvider.notifier)
          .send(List.filled(50, 'word').join(' '));

      final reply = container.read(chatControllerProvider).messages.last;
      expect(reply.isError, isTrue);
      expect(reply.text, contains('about 50 tokens'));
      expect(inference.sentMessages, isEmpty);
    });

    test('starts a fresh conversation before the window overflows', () async {
      final container = createContainer(
        contextWindow: instructionTokens + AiConfig.reservedPrefillTokens + 30,
      );
      final controller = container.read(chatControllerProvider.notifier);
      // Each question fits on its own (20 of 30 free tokens), but not after
      // the first exchange (20 + 3 tokens already used).
      final question = List.filled(20, 'word').join(' ');

      await controller.send(question);
      await controller.send(question);

      final reply = container.read(chatControllerProvider).messages.last;
      expect(reply.historyWasReset, isTrue);
      expect(reply.isError, isFalse);
      expect(inference.closedSessions, 1);
      expect(inference.sentMessages, hasLength(2));
    });

    test('new chat empties the context meter', () async {
      final container = createContainer(contextWindow: 8192);
      final controller = container.read(chatControllerProvider.notifier);

      await controller.send('Hello there');
      await controller.newChat();

      expect(container.read(chatControllerProvider).contextTokens, 0);
    });

    test('preparing to quit closes the model conversation', () async {
      final container = createContainer(contextWindow: 8192);
      final controller = container.read(chatControllerProvider.notifier);
      await controller.send('Hello there');

      await controller.prepareForExit();

      expect(inference.closedSessions, 1);
    });
  });

  group('PerformanceController', () {
    test('saves the speed test so it survives a restart', () async {
      final preferences = await createTestPreferences();
      final inference = FakeInferenceService(installed: true)
        ..speedTestTokensPerSecond = 42;
      List<Override> overrides() => [
        appPreferencesProvider.overrideWithValue(preferences),
        inferenceServiceProvider.overrideWithValue(inference),
      ];
      final first = ProviderContainer(overrides: overrides());
      addTearDown(first.dispose);

      await first.read(performanceControllerProvider.notifier).runSpeedTest();

      final second = ProviderContainer(overrides: overrides());
      addTearDown(second.dispose);
      final restored = second.read(performanceControllerProvider).result;
      expect(restored?.tokensPerSecond, 42);
      expect(restored?.rating, SpeedRating.fast);
    });
  });
}
