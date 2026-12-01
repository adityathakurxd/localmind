import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/theme/app_theme.dart';
import 'onboarding_controller.dart';
import 'widgets/install_step.dart';
import 'widgets/requirements_step.dart';
import 'widgets/welcome_step.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(onboardingControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                _StepIndicator(current: step),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: switch (step) {
                        OnboardingStep.welcome => const WelcomeStep(),
                        OnboardingStep.requirements => const RequirementsStep(),
                        OnboardingStep.install => const InstallStep(),
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks onboarding as done and enters the app. Also used by "Set up later".
Future<void> finishOnboarding(BuildContext context, WidgetRef ref) async {
  await ref.read(onboardingControllerProvider.notifier).complete();
  if (context.mounted) context.go(AppRoutes.chat);
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.current});

  final OnboardingStep current;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const labels = ['Welcome', 'Check device', 'Install models'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (index, label) in labels.indexed) ...[
          if (index > 0)
            Container(
              width: 24,
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: AppColors.border,
            ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: index <= current.index
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
              fontWeight: index == current.index
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }
}
