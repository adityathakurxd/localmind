import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/core/constants/app_constants.dart';
import 'package:material_ui/material_ui.dart' show Size;

import 'helpers/fake_inference_service.dart';
import 'helpers/test_app.dart';

void main() {
  testWidgets('new users start on onboarding', (tester) async {
    await pumpApp(tester, preferences: await createTestPreferences());

    expect(find.text('Welcome to ${AppConstants.appName}'), findsOneWidget);
  });

  testWidgets('onboarding checks the device, installs and enters the app', (
    tester,
  ) async {
    final preferences = await createTestPreferences();
    final inference = FakeInferenceService();
    await pumpApp(tester, preferences: preferences, inference: inference);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Check your device'), findsOneWidget);
    expect(find.textContaining('16 GB installed'), findsOneWidget);

    await tester.tap(find.text('Download model'));
    await tester.pumpAndSettle();
    expect(find.text('LocalMind is ready'), findsOneWidget);
    expect(inference.installed, isTrue);

    await tester.tap(find.text('Open LocalMind'));
    await tester.pumpAndSettle();
    expect(find.text('Start a conversation'), findsOneWidget);
    expect(preferences.isOnboardingComplete, isTrue);
    expect(preferences.installedModel, isNotNull);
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

  testWidgets('returning users skip onboarding', (tester) async {
    await pumpApp(
      tester,
      preferences: await createTestPreferences(onboardingComplete: true),
      inference: FakeInferenceService(installed: true),
    );

    expect(find.text('Model not loaded'), findsOneWidget);
  });

  testWidgets('sidebar navigates between sections', (tester) async {
    await pumpApp(
      tester,
      preferences: await createTestPreferences(onboardingComplete: true),
    );

    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('No documents yet'), findsOneWidget);

    await tester.tap(find.text('Model'));
    await tester.pumpAndSettle();
    expect(find.text('Download model'), findsOneWidget);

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

    expect(find.text(AppConstants.appName), findsNothing);
    expect(find.byTooltip('Documents'), findsOneWidget);

    await tester.tap(find.byTooltip('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('No documents yet'), findsOneWidget);
  });
}
