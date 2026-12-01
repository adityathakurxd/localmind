import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:localmind/core/constants/ai_config.dart';
import 'package:localmind/features/onboarding/device_requirements.dart';
import 'package:localmind/services/device/device_info_service.dart';

/// Reads memory and disk space from the real OS, inside the app sandbox.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('device check reads memory and disk space', (tester) async {
    final report = await DeviceInfoService().check();
    final result = evaluateRequirements(
      report,
      modelSizeBytes: AiConfig.totalDownloadBytes,
    );
    for (final check in result.checks) {
      debugPrint('${check.level.name}: ${check.title} – ${check.message}');
    }

    expect(report.isPlatformSupported, isTrue);
    expect(report.totalMemoryBytes, greaterThan(0));
    expect(report.freeDiskBytes, greaterThan(0));
  });
}
