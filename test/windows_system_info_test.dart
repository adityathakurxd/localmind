import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/services/device/windows_system_info.dart';

void main() {
  const onlyOnWindows = 'Reads the Windows API; runs on Windows only.';
  final skip = Platform.isWindows ? false : onlyOnWindows;

  test('reads installed memory', () {
    expect(WindowsSystemInfo.totalMemoryBytes(), greaterThan(1 << 30));
  }, skip: skip);

  test('reads free disk space of a folder', () {
    expect(
      WindowsSystemInfo.freeDiskBytes(Directory.systemTemp.path),
      greaterThan(0),
    );
  }, skip: skip);
}
