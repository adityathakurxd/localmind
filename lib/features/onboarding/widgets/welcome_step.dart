import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/brand_logo.dart';
import '../../../shared/widgets/status_pill.dart';
import '../onboarding_controller.dart';

class WelcomeStep extends ConsumerWidget {
  const WelcomeStep({super.key});

  static const _principles = [
    (
      icon: Icons.lock_outline,
      tone: StatusTone.info,
      title: 'Private',
      message: 'Your data stays on your device.',
    ),
    (
      icon: Icons.wifi_off_outlined,
      tone: StatusTone.success,
      title: 'Offline',
      message: 'Works without an internet connection.',
    ),
    (
      icon: Icons.memory_outlined,
      tone: StatusTone.warning,
      title: 'Local',
      message: 'Powered by on-device AI.',
    ),
    (
      icon: Icons.auto_stories_outlined,
      tone: StatusTone.danger,
      title: 'Useful',
      message: 'Understands your notes and documents.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandWordmark(height: 44),
        const SizedBox(height: 24),
        Text(
          AppConstants.tagline,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Text(
          'A private knowledge workspace: add your notes and documents, then '
          'ask questions about them. The AI runs on this computer.',
          style: textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 420 ? 2 : 1;
            final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final principle in _principles)
                  SizedBox(
                    width: width,
                    child: _Principle(
                      icon: principle.icon,
                      tone: principle.tone,
                      title: principle.title,
                      message: principle.message,
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: ref
                .read(onboardingControllerProvider.notifier)
                .showRequirements,
            child: const Text('Get started'),
          ),
        ),
      ],
    );
  }
}

class _Principle extends StatelessWidget {
  const _Principle({
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final StatusTone tone;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ToneIcon(icon: icon, tone: tone),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                message,
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
