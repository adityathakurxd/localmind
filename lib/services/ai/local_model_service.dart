import 'package:flutter_edge_ai/flutter_edge_ai.dart';

/// The two on-device models LocalMind uses.
enum ModelKind { chat, embedding }

/// What the app needs from any downloadable on-device model.
abstract interface class LocalModelService {
  String get displayName;
  String get fileName;
  int get downloadSizeBytes;

  bool get isLoaded;
  PreferredBackend? get activeBackend;

  Future<bool> isInstalled();

  /// Downloads the model, verifies its checksum and makes it active.
  Future<void> install({
    required void Function(int percent) onProgress,
    CancelToken? cancelToken,
  });

  /// Loads the installed model into memory. Safe to call more than once.
  Future<void> load();

  Future<void> unload();

  Future<void> uninstall();
}
