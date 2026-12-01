import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'services/ai/inference_service.dart';
import 'services/storage/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (preferences, _) = await (
    AppPreferences.load(),
    InferenceService.initialize(),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [appPreferencesProvider.overrideWithValue(preferences)],
      child: const LocalMindApp(),
    ),
  );
}
