import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/error_messages.dart';
import '../../services/ai/inference_service.dart';
import '../../services/ai/speed_test.dart';
import '../../services/storage/app_preferences.dart';

class PerformanceState {
  const PerformanceState({
    this.result,
    this.isRunning = false,
    this.errorMessage,
  });

  /// The latest speed test, kept across restarts.
  final SpeedTestResult? result;
  final bool isRunning;
  final String? errorMessage;
}

/// Measures how fast Gemma runs on this computer.
class PerformanceController extends Notifier<PerformanceState> {
  @override
  PerformanceState build() =>
      PerformanceState(result: ref.read(appPreferencesProvider).speedTest);

  Future<SpeedTestResult?> runSpeedTest() async {
    if (state.isRunning) return state.result;
    state = PerformanceState(result: state.result, isRunning: true);
    try {
      final result = await ref.read(inferenceServiceProvider).runSpeedTest();
      await ref.read(appPreferencesProvider).setSpeedTest(result);
      if (ref.mounted) state = PerformanceState(result: result);
      return result;
    } catch (error) {
      if (ref.mounted) {
        state = PerformanceState(
          result: state.result,
          errorMessage: describeError(error),
        );
      }
      return null;
    }
  }
}

final performanceControllerProvider =
    NotifierProvider<PerformanceController, PerformanceState>(
      PerformanceController.new,
    );
