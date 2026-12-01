import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:localmind/services/ai/inference_service.dart';

/// Runs Gemma on this machine. The model must already be installed unless
/// the test is started with `--dart-define=ALLOW_MODEL_DOWNLOAD=true`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Gemma streams a reply on device', (tester) async {
    await InferenceService.initialize();
    final service = InferenceService();

    if (!await service.isModelInstalled()) {
      const allowDownload = bool.fromEnvironment('ALLOW_MODEL_DOWNLOAD');
      expect(allowDownload, isTrue, reason: 'Install the model first.');
      var lastReported = -1;
      await service.installModel(
        onProgress: (percent) {
          if (percent ~/ 10 != lastReported ~/ 10) {
            lastReported = percent;
            debugPrint('download: $percent%');
          }
        },
      );
    }

    final loadWatch = Stopwatch()..start();
    await service.loadModel();
    debugPrint('loaded in ${loadWatch.elapsed} on ${service.activeBackend}');

    final chat = await service.openChat();
    final replyWatch = Stopwatch()..start();
    final tokens = await chat
        .send('What is the capital of France? Answer in one word.')
        .toList();
    final reply = tokens.join();
    debugPrint('reply in ${replyWatch.elapsed}: "$reply"');

    expect(reply.toLowerCase(), contains('paris'));

    final followUp = await chat.send('And of Italy?').toList();
    debugPrint('follow-up: "${followUp.join()}"');
    expect(followUp.join().toLowerCase(), contains('rome'));

    await chat.close();
    await service.unloadModel();
  }, timeout: const Timeout(Duration(minutes: 60)));
}
