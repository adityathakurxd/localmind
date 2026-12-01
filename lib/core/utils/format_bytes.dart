/// File and download sizes, in decimal units (1 GB = 1000³ bytes), matching
/// how download sites and file managers report them.
String formatBytes(int bytes) => _format(bytes, 1000);

/// Installed memory, in binary units, so a 16 GiB machine reads "16 GB".
String formatMemory(int bytes) => _format(bytes, 1024);

String _format(int bytes, int base) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= base && unit < units.length - 1) {
    value /= base;
    unit++;
  }
  final isWhole = value == value.roundToDouble();
  final digits = unit == 0 || value >= 100 || isWhole ? 0 : 1;
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}
