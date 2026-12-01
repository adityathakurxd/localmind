import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/core/utils/format_bytes.dart';
import 'package:localmind/features/onboarding/device_requirements.dart';
import 'package:localmind/services/device/device_info_service.dart';

import 'helpers/test_app.dart';

const modelSize = 2588147712;

DeviceReport device({
  bool supported = true,
  int? memory = 16 * gib,
  int? disk = 100 * gib,
}) => DeviceReport(
  platformLabel: 'Test OS',
  isPlatformSupported: supported,
  totalMemoryBytes: memory,
  freeDiskBytes: disk,
);

CheckLevel levelOf(RequirementsResult result, String title) =>
    result.checks.firstWhere((c) => c.title == title).level;

void main() {
  test('a capable device passes every check', () {
    final result = evaluateRequirements(device(), modelSizeBytes: modelSize);

    expect(result.canInstall, isTrue);
    expect(result.hasWarnings, isFalse);
  });

  test('low memory warns but never blocks', () {
    for (final memory in [7 * gib, 4 * gib, null]) {
      final result = evaluateRequirements(
        device(memory: memory),
        modelSizeBytes: modelSize,
      );

      expect(levelOf(result, 'Memory'), CheckLevel.warning);
      expect(result.canInstall, isTrue, reason: 'memory: $memory');
    }
  });

  test('not enough disk for the model blocks the download', () {
    final result = evaluateRequirements(
      device(disk: 1 * gib),
      modelSizeBytes: modelSize,
    );

    expect(levelOf(result, 'Disk space'), CheckLevel.fail);
    expect(result.canInstall, isFalse);
  });

  test('tight disk space only warns', () {
    final result = evaluateRequirements(
      device(disk: modelSize + 100 * 1024 * 1024),
      modelSizeBytes: modelSize,
    );

    expect(levelOf(result, 'Disk space'), CheckLevel.warning);
    expect(result.canInstall, isTrue);
  });

  test('an unsupported processor blocks installation', () {
    final result = evaluateRequirements(
      device(supported: false),
      modelSizeBytes: modelSize,
    );

    expect(levelOf(result, 'Platform'), CheckLevel.fail);
    expect(result.canInstall, isFalse);
  });

  test('sizes are formatted for people', () {
    expect(formatBytes(modelSize), '2.6 GB');
    expect(formatMemory(16 * gib), '16 GB');
    expect(formatBytes(512), '512 B');
  });
}
