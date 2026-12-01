import 'dart:io';

import 'package:flutter_edge_ai_sqlite/flutter_edge_ai_sqlite.dart';
import 'package:path/path.dart' as p;

/// Points the sqlite-vec store at the `vec0` library that `flutter test`
/// builds into `build/native_assets/`. In the app, Native Assets bundles it.
void useHostVec0Library() {
  final library = switch (Platform.operatingSystem) {
    'macos' => 'macos/libvec0.dylib',
    'linux' => 'linux/libvec0.so',
    'windows' => 'windows/vec0.dll',
    final os => throw UnsupportedError('No vec0 build for $os'),
  };
  SqliteVectorStore.debugOverrideDylibPath = p.absolute(
    'build',
    'native_assets',
    library,
  );
}
