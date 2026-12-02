import 'dart:ui' show AppExitResponse;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import 'app_shutdown.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class LocalMindApp extends ConsumerStatefulWidget {
  const LocalMindApp({super.key});

  @override
  ConsumerState<LocalMindApp> createState() => _LocalMindAppState();
}

class _LocalMindAppState extends ConsumerState<LocalMindApp> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onExitRequested: () async {
      await shutDown(ref);
      return AppExitResponse.exit;
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
