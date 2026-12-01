import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// The meaning of a status, which picks one of the brand pastels.
enum StatusTone {
  /// In progress or informational: light blue.
  info(AppColors.lightBlue, AppColors.onLightBlue),

  /// Done and working: green.
  success(AppColors.green, AppColors.onGreen),

  /// Needs attention but not broken: yellow.
  warning(AppColors.yellow, AppColors.onYellow),

  /// Failed: coral.
  danger(AppColors.coral, AppColors.onCoral),

  /// Inactive: neutral grey.
  neutral(AppColors.surfaceMuted, AppColors.textSecondary);

  const StatusTone(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

/// A small rounded label in a brand pastel.
class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    required this.tone,
    this.icon,
    super.key,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: tone.foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tone.foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An icon on a pastel rounded square, for lists and highlights.
class ToneIcon extends StatelessWidget {
  const ToneIcon({
    required this.icon,
    required this.tone,
    this.size = 36,
    super.key,
  });

  final IconData icon;
  final StatusTone tone;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: tone.background,
      borderRadius: BorderRadius.circular(AppTheme.radius),
    ),
    child: Icon(icon, size: size * 0.5, color: tone.foreground),
  );
}
