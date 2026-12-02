import 'dart:ffi';

import 'package:ffi/ffi.dart';

/// Memory and disk readings straight from the Windows API (`kernel32.dll`).
///
/// Calling the API directly is instant and works on locked-down PCs, unlike
/// starting PowerShell, which delays the first frame by up to seconds and can
/// be blocked by policy. Only call these on Windows.
abstract final class WindowsSystemInfo {
  /// Installed physical memory, from `GlobalMemoryStatusEx`.
  static int? totalMemoryBytes() {
    final status = calloc<_MemoryStatusEx>();
    try {
      status.ref.length = sizeOf<_MemoryStatusEx>();
      if (_globalMemoryStatusEx(status) == 0) return null;
      return status.ref.totalPhysical;
    } finally {
      calloc.free(status);
    }
  }

  /// Free space this user may use on the volume holding [path], from
  /// `GetDiskFreeSpaceExW`.
  static int? freeDiskBytes(String path) {
    final directory = path.toNativeUtf16();
    final available = calloc<Uint64>();
    try {
      final ok = _getDiskFreeSpaceEx(directory, available, nullptr, nullptr);
      return ok == 0 ? null : available.value;
    } finally {
      calloc
        ..free(directory)
        ..free(available);
    }
  }
}

/// `MEMORYSTATUSEX`: 64 bytes; `dwLength` must be set before the call.
final class _MemoryStatusEx extends Struct {
  @Uint32()
  external int length;

  @Uint32()
  external int memoryLoad;

  @Uint64()
  external int totalPhysical;

  @Uint64()
  external int availablePhysical;

  @Uint64()
  external int totalPageFile;

  @Uint64()
  external int availablePageFile;

  @Uint64()
  external int totalVirtual;

  @Uint64()
  external int availableVirtual;

  @Uint64()
  external int availableExtendedVirtual;
}

final _kernel32 = DynamicLibrary.open('kernel32.dll');

final _globalMemoryStatusEx = _kernel32
    .lookupFunction<
      Int32 Function(Pointer<_MemoryStatusEx>),
      int Function(Pointer<_MemoryStatusEx>)
    >('GlobalMemoryStatusEx');

final _getDiskFreeSpaceEx = _kernel32
    .lookupFunction<
      Int32 Function(
        Pointer<Utf16>,
        Pointer<Uint64>,
        Pointer<Uint64>,
        Pointer<Uint64>,
      ),
      int Function(
        Pointer<Utf16>,
        Pointer<Uint64>,
        Pointer<Uint64>,
        Pointer<Uint64>,
      )
    >('GetDiskFreeSpaceExW');
