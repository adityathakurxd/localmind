import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/storage/app_preferences.dart';
import '../model_management/model_controller.dart';
import '../model_management/performance_controller.dart';

enum OnboardingStep { welcome, requirements, install }

class OnboardingController extends Notifier<OnboardingStep> {
  @override
  OnboardingStep build() => OnboardingStep.welcome;

  void showRequirements() => state = OnboardingStep.requirements;

  void back() => state = OnboardingStep.welcome;

  /// Moves to the install step and prepares both models in turn: the chat
  /// model, then the embedding model. Models that are already installed are
  /// only loaded. Then measures how fast Gemma runs on this computer.
  Future<void> startInstall() async {
    state = OnboardingStep.install;
    for (final kind in ModelKind.values) {
      final ready = await ref
          .read(modelControllerProvider(kind).notifier)
          .ensureReady();
      if (!ready || !ref.mounted) return;
    }
    await ref.read(performanceControllerProvider.notifier).runSpeedTest();
  }

  Future<void> complete() =>
      ref.read(appPreferencesProvider).setOnboardingComplete();
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingStep>(
      OnboardingController.new,
    );
