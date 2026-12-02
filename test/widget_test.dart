import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/core/constants/app_constants.dart';
import 'package:localmind/services/ai/local_model_service.dart';
import 'package:localmind/shared/widgets/brand_logo.dart';
import 'package:material_ui/material_ui.dart' show Size;

import 'helpers/fake_embedding_service.dart';
import 'helpers/fake_inference_service.dart';
import 'helpers/test_app.dart';

void main() {
  testWidgets('new users start on onboarding', (tester) async {
    await pumpApp(tester, preferences: await createTestPreferences());

    expect(find.text(AppConstants.tagline), findsOneWidget);
  });

  testWidgets('onboarding checks the device, installs and enters the app', (
    tester,
  ) async {
    final preferences = await createTestPreferences();
    final inference = FakeInferenceService();
    final embedding = FakeEmbeddingService(installed: false);
    await pumpApp(
      tester,
      preferences: preferences,
      inference: inference,
      embedding: embedding,
    );

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Check your device'), findsOneWidget);
    expect(find.textContaining('16 GB installed'), findsOneWidget);

    await tester.tap(find.text('Download models'));
    await tester.pumpAndSettle();
    expect(find.text('LocalMind is ready'), findsOneWidget);
    expect(inference.installed, isTrue);
    expect(embedding.installed, isTrue);

    await tester.tap(find.text('Open LocalMind'));
    await tester.pumpAndSettle();
    expect(find.text('How can I help?'), findsOneWidget);
    expect(find.text('Add documents'), findsOneWidget);
    expect(preferences.isOnboardingComplete, isTrue);
    for (final kind in ModelKind.values) {
      expect(preferences.installedModel(kind), isNotNull);
    }
  });

  testWidgets('a slow computer gets a warning but can continue', (
    tester,
  ) async {
    final preferences = await createTestPreferences();
    final inference = FakeInferenceService()..speedTestTokensPerSecond = 2;
    await pumpApp(
      tester,
      preferences: preferences,
      inference: inference,
      embedding: FakeEmbeddingService(installed: false),
    );

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download models'));
    await tester.pumpAndSettle();

    expect(find.text('This computer is slow for LocalMind'), findsOneWidget);
    expect(inference.speedTests, 1);

    await tester.tap(find.text('Continue anyway'));
    await tester.pumpAndSettle();
    expect(find.text('How can I help?'), findsOneWidget);
    expect(preferences.speedTest?.tokensPerSecond, 2);
  });

  testWidgets('set up later enters the app without a model', (tester) async {
    final preferences = await createTestPreferences();
    await pumpApp(tester, preferences: preferences);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up later'));
    await tester.pumpAndSettle();

    expect(find.text('Model not ready'), findsOneWidget);
    expect(preferences.isOnboardingComplete, isTrue);
  });

  testWidgets('returning users skip onboarding and the model loads', (
    tester,
  ) async {
    final inference = FakeInferenceService(installed: true);
    await pumpApp(
      tester,
      preferences: await createTestPreferences(onboardingComplete: true),
      inference: inference,
    );

    expect(inference.loaded, isTrue);
    expect(find.text('How can I help?'), findsOneWidget);
  });

  testWidgets('sidebar navigates between sections', (tester) async {
    await pumpApp(
      tester,
      preferences: await createTestPreferences(onboardingComplete: true),
    );

    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('No documents yet'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Download model'), findsNWidgets(2));
    expect(find.text('Storage and data'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('Model not ready'), findsOneWidget);
  });

  testWidgets('sidebar collapses to icons in narrow windows', (tester) async {
    await pumpApp(
      tester,
      preferences: await createTestPreferences(onboardingComplete: true),
      size: const Size(760, 600),
    );

    expect(find.byType(BrandWordmark), findsNothing);
    expect(find.byType(BrandSymbol), findsOneWidget);
    expect(find.byTooltip('Documents'), findsOneWidget);

    await tester.tap(find.byTooltip('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('No documents yet'), findsOneWidget);
  });
}
