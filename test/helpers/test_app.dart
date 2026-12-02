import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/app/app.dart';
import 'package:localmind/features/documents/documents_controller.dart';
import 'package:localmind/features/model_management/settings_screen.dart';
import 'package:localmind/services/database/conversation_store.dart';
import 'package:localmind/services/database/entities.dart';
import 'package:localmind/services/embeddings/embedding_service.dart';
import 'package:localmind/services/ai/inference_service.dart';
import 'package:localmind/services/device/device_info_service.dart';
import 'package:localmind/services/storage/app_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_embedding_service.dart';
import 'fake_inference_service.dart';

const gib = 1024 * 1024 * 1024;

const capableDevice = DeviceReport(
  platformLabel: 'macOS (Apple Silicon)',
  isPlatformSupported: true,
  totalMemoryBytes: 16 * gib,
  freeDiskBytes: 100 * gib,
);

/// Real [AppPreferences] backed by an in-memory store.
Future<AppPreferences> createTestPreferences({
  bool onboardingComplete = false,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final preferences = await AppPreferences.load();
  if (onboardingComplete) await preferences.setOnboardingComplete();
  return preferences;
}

/// Documents list without a database, for widget tests.
class FakeDocumentsController extends DocumentsController {
  FakeDocumentsController([this.documents = const []]);

  final List<KnowledgeDocument> documents;

  @override
  Future<List<KnowledgeDocument>> build() async => documents;
}

class FakeDeviceInfoService implements DeviceInfoService {
  FakeDeviceInfoService([this.report = capableDevice]);

  final DeviceReport report;

  @override
  Future<DeviceReport> check() async => report;

  @override
  Future<int?> totalMemoryBytes() async => report.totalMemoryBytes;

  @override
  Future<int?> appMemoryBytes() async => 900 * 1024 * 1024;
}

List<Override> testOverrides({
  required AppPreferences preferences,
  FakeInferenceService? inference,
  FakeEmbeddingService? embedding,
  DeviceReport device = capableDevice,
}) => [
  appPreferencesProvider.overrideWithValue(preferences),
  inferenceServiceProvider.overrideWithValue(
    inference ?? FakeInferenceService(),
  ),
  deviceInfoServiceProvider.overrideWithValue(FakeDeviceInfoService(device)),
  embeddingServiceProvider.overrideWithValue(
    embedding ?? FakeEmbeddingService(installed: false),
  ),
  documentsControllerProvider.overrideWith(FakeDocumentsController.new),
  conversationListProvider.overrideWith((ref) async => []),
  storageUsageProvider.overrideWith(
    (ref) async =>
        const StorageUsage(location: '/test', modelBytes: 2000, dataBytes: 100),
  ),
];

Future<void> pumpApp(
  WidgetTester tester, {
  required AppPreferences preferences,
  FakeInferenceService? inference,
  FakeEmbeddingService? embedding,
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(
        preferences: preferences,
        inference: inference,
        embedding: embedding,
      ),
      child: const LocalMindApp(),
    ),
  );
  await tester.pumpAndSettle();
}
