import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter_edge_ai_diagnostics/flutter_edge_ai_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/ai_config.dart';

class DeviceReport {
  const DeviceReport({
    required this.platformLabel,
    required this.isPlatformSupported,
    this.totalMemoryBytes,
    this.freeDiskBytes,
  });

  final String platformLabel;
  final bool isPlatformSupported;

  /// Null when the value could not be read.
  final int? totalMemoryBytes;
  final int? freeDiskBytes;
}

/// Reads the facts the onboarding needs from the operating system.
///
/// Every reading is best effort: a value that cannot be read is reported as
/// null and the UI explains that it could not be checked.
class DeviceInfoService {
  Future<DeviceReport> check() async {
    final modelDirectory = await getApplicationSupportDirectory();
    final abi = Abi.current();
    final results = await Future.wait([
      totalMemoryBytes(),
      _freeDiskBytes(modelDirectory.path),
    ]);
    return DeviceReport(
      platformLabel: _platformLabel(abi),
      isPlatformSupported: AiConfig.supportedAbis.contains(abi),
      totalMemoryBytes: results[0],
      freeDiskBytes: results[1],
    );
  }

  /// Memory this app holds right now, as the OS counts it (on macOS the
  /// figure Activity Monitor shows, GPU memory included). Null if unknown.
  Future<int?> appMemoryBytes() async {
    try {
      if (!FlutterEdgeAiDiagnostics.isSupported) return null;
      return (await FlutterEdgeAiDiagnostics.memorySnapshot()).anonymousBytes;
    } catch (_) {
      return null;
    }
  }

  /// Installed memory, or null if it cannot be read.
  Future<int?> totalMemoryBytes() async {
    try {
      if (Platform.isMacOS) {
        final result = await Process.run('/usr/sbin/sysctl', [
          '-n',
          'hw.memsize',
        ]);
        return int.tryParse((result.stdout as String).trim());
      }
      if (Platform.isLinux) {
        final memInfo = await File('/proc/meminfo').readAsLines();
        final line = memInfo.firstWhere((l) => l.startsWith('MemTotal:'));
        final kilobytes = int.parse(line.split(RegExp(r'\s+'))[1]);
        return kilobytes * 1024;
      }
      if (Platform.isWindows) {
        return await _powershellInt(
          '(Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory',
        );
      }
    } catch (_) {
      // Reported as unknown.
    }
    return null;
  }

  Future<int?> _freeDiskBytes(String path) async {
    try {
      if (Platform.isMacOS || Platform.isLinux) {
        final result = await Process.run('df', ['-Pk', path]);
        final lines = (result.stdout as String).trim().split('\n');
        final availableKilobytes = int.parse(
          lines.last.split(RegExp(r'\s+'))[3],
        );
        return availableKilobytes * 1024;
      }
      if (Platform.isWindows) {
        final drive = path.substring(0, 1);
        return await _powershellInt('(Get-PSDrive -Name $drive).Free');
      }
    } catch (_) {
      // Reported as unknown.
    }
    return null;
  }

  Future<int?> _powershellInt(String command) async {
    final result = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      command,
    ]);
    return int.tryParse((result.stdout as String).trim());
  }

  String _platformLabel(Abi abi) => switch (abi) {
    Abi.macosArm64 => 'macOS (Apple Silicon)',
    Abi.macosX64 => 'macOS (Intel)',
    Abi.windowsX64 => 'Windows (x64)',
    Abi.windowsArm64 => 'Windows (ARM64)',
    Abi.linuxX64 => 'Linux (x64)',
    Abi.linuxArm64 => 'Linux (ARM64)',
    _ => abi.toString(),
  };
}

final deviceInfoServiceProvider = Provider<DeviceInfoService>(
  (ref) => DeviceInfoService(),
);

final deviceReportProvider = FutureProvider<DeviceReport>(
  (ref) => ref.watch(deviceInfoServiceProvider).check(),
);
