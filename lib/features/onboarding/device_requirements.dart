import '../../core/constants/ai_config.dart';
import '../../core/utils/format_bytes.dart';
import '../../services/device/device_info_service.dart';

enum CheckLevel { pass, warning, fail }

class RequirementCheck {
  const RequirementCheck({
    required this.title,
    required this.message,
    required this.level,
  });

  final String title;
  final String message;
  final CheckLevel level;
}

class RequirementsResult {
  const RequirementsResult(this.checks);

  final List<RequirementCheck> checks;

  /// False only when the model cannot work at all on this device.
  bool get canInstall => checks.every((c) => c.level != CheckLevel.fail);

  bool get hasWarnings => checks.any((c) => c.level == CheckLevel.warning);
}

/// Compares the device with what the model needs.
///
/// Memory never blocks installation: the user decides after reading the
/// warning. Only an unsupported processor or too little disk space, which make
/// the model impossible to run or download, are failures.
RequirementsResult evaluateRequirements(
  DeviceReport device, {
  required int modelSizeBytes,
}) {
  return RequirementsResult([
    _platformCheck(device),
    _memoryCheck(device.totalMemoryBytes),
    _diskCheck(device.freeDiskBytes, modelSizeBytes),
  ]);
}

RequirementCheck _platformCheck(DeviceReport device) {
  if (device.isPlatformSupported) {
    return RequirementCheck(
      title: 'Platform',
      message: '${device.platformLabel} is supported.',
      level: CheckLevel.pass,
    );
  }
  return RequirementCheck(
    title: 'Platform',
    message:
        'The on-device engine has no build for ${device.platformLabel}. '
        'The model cannot run on this computer.',
    level: CheckLevel.fail,
  );
}

RequirementCheck _memoryCheck(int? totalBytes) {
  if (totalBytes == null) {
    return const RequirementCheck(
      title: 'Memory',
      message:
          'Could not read the installed memory. '
          '8 GB or more is recommended.',
      level: CheckLevel.warning,
    );
  }
  final total = formatMemory(totalBytes);
  if (totalBytes >= AiConfig.recommendedMemoryBytes) {
    return RequirementCheck(
      title: 'Memory',
      message: '$total installed. That is enough to run the model.',
      level: CheckLevel.pass,
    );
  }
  if (totalBytes >= AiConfig.lowMemoryBytes) {
    return RequirementCheck(
      title: 'Memory',
      message:
          '$total installed. The model should run, but close other large '
          'apps for the best experience.',
      level: CheckLevel.warning,
    );
  }
  return RequirementCheck(
    title: 'Memory',
    message:
        '$total installed, below the recommended 8 GB. Loading the model '
        'may fail or be slow. You can still try.',
    level: CheckLevel.warning,
  );
}

RequirementCheck _diskCheck(int? freeBytes, int modelSizeBytes) {
  final needed = formatBytes(modelSizeBytes);
  if (freeBytes == null) {
    return RequirementCheck(
      title: 'Disk space',
      message: 'Could not read free disk space. The model needs $needed.',
      level: CheckLevel.warning,
    );
  }
  final free = formatBytes(freeBytes);
  if (freeBytes < modelSizeBytes) {
    return RequirementCheck(
      title: 'Disk space',
      message: 'The model needs $needed but only $free is free.',
      level: CheckLevel.fail,
    );
  }
  if (freeBytes < modelSizeBytes + AiConfig.diskHeadroomBytes) {
    return RequirementCheck(
      title: 'Disk space',
      message: '$free free. The $needed model fits, but space will be tight.',
      level: CheckLevel.warning,
    );
  }
  return RequirementCheck(
    title: 'Disk space',
    message: '$free free. The model needs $needed.',
    level: CheckLevel.pass,
  );
}
