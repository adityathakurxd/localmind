import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'services/ai/inference_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await InferenceService.initialize();
  runApp(const ProviderScope(child: LocalMindApp()));
}
