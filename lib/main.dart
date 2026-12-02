import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/constants/ai_config.dart';
import 'services/ai/inference_service.dart';
import 'services/device/device_info_service.dart';
import 'services/storage/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (preferences, _, memory) = await (
    AppPreferences.load(),
    InferenceService.initialize(),
    DeviceInfoService().totalMemoryBytes(),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(preferences),
        contextWindowProvider.overrideWithValue(
          AiConfig.contextWindowFor(memory),
        ),
      ],
      child: const LocalMindApp(),
    ),
  );
}
