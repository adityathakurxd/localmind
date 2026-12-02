import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// CPU time used by this process so far, from `getrusage` (macOS, Linux).
///
/// Comparing two readings around some work gives its CPU usage: 100% means
/// one core was busy the whole time. Returns null where it is not available
/// (Windows).
Duration? processCpuTime() {
  if (!Platform.isMacOS && !Platform.isLinux) return null;
  final usage = calloc<_RUsage>();
  try {
    if (_getrusage(_rusageSelf, usage) != 0) return null;
    final user = usage.ref.userTime;
    final system = usage.ref.systemTime;
    return Duration(
      seconds: user.seconds + system.seconds,
      microseconds: user.microseconds + system.microseconds,
    );
  } finally {
    calloc.free(usage);
  }
}

/// CPU usage of the work between [start] and now, in percent of one core.
double? cpuPercentSince(Duration? start, Duration wallTime) {
  final end = processCpuTime();
  if (start == null || end == null || wallTime == Duration.zero) return null;
  return (end - start).inMicroseconds / wallTime.inMicroseconds * 100;
}

const _rusageSelf = 0;

// `struct timeval`: 64-bit seconds, then microseconds. macOS stores the
// microseconds as 32 bits plus padding, Linux as 64 bits; reading the low 32
// bits works for both because microseconds stay below one million.
final class _TimeVal extends Struct {
  @Int64()
  external int seconds;

  @Int32()
  external int microseconds;

  @Int32()
  external int padding;
}

// `struct rusage`: user time, system time, then 14 longs this code ignores.
final class _RUsage extends Struct {
  external _TimeVal userTime;
  external _TimeVal systemTime;

  @Array(14)
  external Array<Int64> rest;
}

final _getrusage = DynamicLibrary.process()
    .lookupFunction<
      Int32 Function(Int32, Pointer<_RUsage>),
      int Function(int, Pointer<_RUsage>)
    >('getrusage');
