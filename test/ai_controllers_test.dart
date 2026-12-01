import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/features/chat/chat_controller.dart';
import 'package:localmind/features/model_management/model_controller.dart';
import 'package:localmind/services/ai/inference_service.dart';

import 'helpers/fake_inference_service.dart';

ProviderContainer createContainer(FakeInferenceService service) {
  final container = ProviderContainer(
    overrides: [inferenceServiceProvider.overrideWithValue(service)],
  );
  addTearDown(container.dispose);
  return container;
}

Future<ModelState> settledModelState(ProviderContainer container) async {
  container.read(modelControllerProvider);
  await pumpEventQueue();
  return container.read(modelControllerProvider);
}

void main() {
  group('ModelController', () {
    test('reports a missing model', () async {
      final container = createContainer(FakeInferenceService());

      final state = await settledModelState(container);

      expect(state.status, ModelStatus.notInstalled);
    });

    test('installs then loads the model', () async {
      final service = FakeInferenceService();
      final container = createContainer(service);
      await settledModelState(container);

      await container.read(modelControllerProvider.notifier).install();

      expect(service.installed, isTrue);
      expect(container.read(modelControllerProvider).status, ModelStatus.ready);
    });

    test('a failed download can be retried', () async {
      final service = FakeInferenceService()
        ..installError = const DownloadException(
          DownloadError.network('offline'),
        );
      final container = createContainer(service);
      final controller = container.read(modelControllerProvider.notifier);
      await settledModelState(container);

      await controller.install();
      final failed = container.read(modelControllerProvider);
      expect(failed.status, ModelStatus.error);
      expect(failed.errorMessage, contains('internet connection'));

      service.installError = null;
      await controller.retry();
      expect(container.read(modelControllerProvider).status, ModelStatus.ready);
    });

    test('a load failure keeps the model marked as installed', () async {
      final service = FakeInferenceService(installed: true)
        ..loadError = StateError('GPU unavailable');
      final container = createContainer(service);
      await settledModelState(container);

      await container.read(modelControllerProvider.notifier).load();

      final state = container.read(modelControllerProvider);
      expect(state.status, ModelStatus.error);
      expect(state.isInstalled, isTrue);
    });
  });

  group('ChatController', () {
    test('streams the reply into the last message', () async {
      final service = FakeInferenceService(
        installed: true,
        replyTokens: ['Hello', ', ', 'world'],
      );
      final container = createContainer(service);

      await container.read(chatControllerProvider.notifier).send('  Hi  ');

      final chat = container.read(chatControllerProvider);
      expect(service.sentMessages, ['Hi']);
      expect(chat.messages.map((m) => m.text), ['Hi', 'Hello, world']);
      expect(chat.messages.first.isUser, isTrue);
      expect(chat.isGenerating, isFalse);
    });

    test('ignores empty messages', () async {
      final service = FakeInferenceService(installed: true);
      final container = createContainer(service);

      await container.read(chatControllerProvider.notifier).send('   ');

      expect(container.read(chatControllerProvider).messages, isEmpty);
      expect(service.sentMessages, isEmpty);
    });

    test('new chat closes the session and clears messages', () async {
      final service = FakeInferenceService(installed: true, replyTokens: ['A']);
      final container = createContainer(service);
      final controller = container.read(chatControllerProvider.notifier);

      await controller.send('One');
      await controller.newChat();

      expect(container.read(chatControllerProvider).messages, isEmpty);
      expect(service.closedSessions, 1);
    });
  });
}
