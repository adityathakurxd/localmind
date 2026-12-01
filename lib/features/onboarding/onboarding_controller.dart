import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/storage/app_preferences.dart';
import '../model_management/model_controller.dart';

enum OnboardingStep { welcome, requirements, install }

class OnboardingController extends Notifier<OnboardingStep> {
  @override
  OnboardingStep build() => OnboardingStep.welcome;

  void showRequirements() => state = OnboardingStep.requirements;

  void back() => state = OnboardingStep.welcome;

  /// Moves to the install step and starts whatever the model still needs:
  /// a download, or only loading an already installed model.
  Future<void> startInstall() async {
    state = OnboardingStep.install;
    final model = ref.read(modelControllerProvider.notifier);
    final status = ref.read(modelControllerProvider);
    if (status.status == ModelStatus.ready) return;
    await (status.isInstalled ? model.load() : model.install());
  }

  Future<void> complete() =>
      ref.read(appPreferencesProvider).setOnboardingComplete();
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingStep>(
      OnboardingController.new,
    );
