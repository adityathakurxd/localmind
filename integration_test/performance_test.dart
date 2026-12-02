import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:localmind/core/constants/ai_config.dart';
import 'package:localmind/core/utils/format_bytes.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/device/device_info_service.dart';

/// Measures Gemma on this computer: speed and CPU usage on GPU and CPU, and
/// what the context window sizes cost. Prints a report; the chat model must
/// be installed.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final device = DeviceInfoService();
  Future<String> memory() async {
    final bytes = await device.appMemoryBytes();
    return bytes == null ? 'unknown' : formatMemory(bytes);
  }

  setUpAll(InferenceService.initialize);

  testWidgets('speed and CPU usage per backend', (tester) async {
    for (final backend in [PreferredBackend.gpu, PreferredBackend.cpu]) {
      final service = InferenceService(preferredBackend: backend);
      final load = Stopwatch()..start();
      await service.load();
      load.stop();
      final result = await service.runSpeedTest();
      debugPrint(
        'PERFORMANCE ${backend.name}: load ${load.elapsedMilliseconds} ms, '
        'first token ${result.timeToFirstToken.inMilliseconds} ms, '
        '${result.tokensPerSecond.toStringAsFixed(1)} tokens/s, '
        'CPU ${result.cpuPercent?.round()}%, rating ${result.rating.name}, '
        'memory ${await memory()}',
      );
      expect(result.tokensPerSecond, greaterThan(1));
      await service.unload();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('context windows and their memory cost', (tester) async {
    final notes = List.generate(
      300,
      (i) =>
          'Note $i: the quarterly report lists revenue, costs and hiring '
          'plans for team $i.',
    ).join(' ');

    for (final window in [
      AiConfig.defaultContextWindowTokens,
      AiConfig.largeContextWindowTokens,
    ]) {
      final service = InferenceService(contextWindowTokens: window);
      final chat = await service.openChat();
      final promptTokens = await chat.countTokens(notes);
      final watch = Stopwatch()..start();
      String outcome;
      try {
        await chat.send('$notes\n\nHow many notes are there?').drain<void>();
        outcome = 'answered in ${watch.elapsedMilliseconds} ms';
      } on ContextLimitException {
        outcome = 'refused (does not fit)';
      }
      debugPrint(
        'PERFORMANCE window $window: $promptTokens-token prompt $outcome, '
        'memory ${await memory()}',
      );
      if (window >= promptTokens + AiConfig.reservedPrefillTokens) {
        expect(outcome, startsWith('answered'));
      } else {
        expect(outcome, startsWith('refused'));
      }
      await chat.close();
      await service.unload();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
