import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../services/storage/app_preferences.dart';
import 'brand_logo.dart';
import 'status_pill.dart';

class SidebarDestination {
  const SidebarDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Order must match the branches in `routerProvider`.
const sidebarDestinations = [
  SidebarDestination(
    label: 'Chat',
    icon: Icons.chat_bubble_outline,
    selectedIcon: Icons.chat_bubble,
  ),
  SidebarDestination(
    label: 'Documents',
    icon: Icons.description_outlined,
    selectedIcon: Icons.description,
  ),
  SidebarDestination(
    label: 'Settings',
    icon: Icons.tune_outlined,
    selectedIcon: Icons.tune,
  ),
];

/// Whether the user collapsed the sidebar; remembered across restarts.
class SidebarCollapsedNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(appPreferencesProvider).isSidebarCollapsed;

  void toggle() {
    state = !state;
    ref.read(appPreferencesProvider).setSidebarCollapsed(state);
  }
}

final sidebarCollapsedProvider =
    NotifierProvider<SidebarCollapsedNotifier, bool>(
      SidebarCollapsedNotifier.new,
    );

class Sidebar extends StatelessWidget {
  const Sidebar({
    required this.selectedIndex,
    required this.isCollapsed,
    required this.onDestinationSelected,
    this.onToggle,
    super.key,
  });

  final int selectedIndex;
  final bool isCollapsed;
  final ValueChanged<int> onDestinationSelected;

  /// Collapses or expands the sidebar. Null when the window is too narrow
  /// for the full sidebar, which then stays collapsed.
  final VoidCallback? onToggle;

  /// Below this width the content switches to icons, also mid-animation.
  static const _labelsMinWidth = 160.0;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sidebar,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: isCollapsed
            ? AppConstants.compactSidebarWidth
            : AppConstants.sidebarWidth,
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < _labelsMinWidth;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BrandBand(isCompact: compact),
                  const SizedBox(height: 16),
                  for (final (index, destination)
                      in sidebarDestinations.indexed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                      child: _SidebarItem(
                        destination: destination,
                        isSelected: index == selectedIndex,
                        isCompact: compact,
                        onTap: () => onDestinationSelected(index),
                      ),
                    ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (onToggle != null)
                          _CollapseButton(
                            isCollapsed: isCollapsed,
                            isCompact: compact,
                            onPressed: onToggle!,
                          ),
                        const SizedBox(height: 8),
                        _OfflineBadge(isCompact: compact),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The Red Horizon gradient band with the logo in white.
class _BrandBand extends StatelessWidget {
  const _BrandBand({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    return Container(
      height: 72,
      decoration: const BoxDecoration(gradient: AppColors.redHorizon),
      child: CustomPaint(
        painter: const _HalftonePainter(),
        child: isCompact
            ? const Center(child: BrandSymbol(size: 34, color: white))
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const BrandSymbol(size: 34, color: white),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        AppConstants.appName,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: white,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// A halftone dot screen that fades from left to right, as in the
/// "Red Horizon (Halftone)" gradient.
class _HalftonePainter extends CustomPainter {
  const _HalftonePainter();

  static const _spacing = 6.0;
  static const _maxRadius = 1.6;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.12);
    for (var y = _spacing / 2; y < size.height; y += _spacing) {
      final offset = (y ~/ _spacing).isOdd ? _spacing / 2 : 0.0;
      for (var x = offset; x < size.width; x += _spacing) {
        final radius = _maxRadius * (1 - x / size.width);
        if (radius < 0.3) continue;
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HalftonePainter oldDelegate) => false;
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.destination,
    required this.isSelected,
    required this.isCompact,
    required this.onTap,
  });

  final SidebarDestination destination;
  final bool isSelected;
  final bool isCompact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      isSelected ? destination.selectedIcon : destination.icon,
      size: 20,
    );

    if (isCompact) {
      return Tooltip(
        message: destination.label,
        child: ListTile(selected: isSelected, onTap: onTap, title: icon),
      );
    }

    return ListTile(
      selected: isSelected,
      onTap: onTap,
      leading: icon,
      minLeadingWidth: 20,
      title: Text(
        destination.label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _CollapseButton extends StatelessWidget {
  const _CollapseButton({
    required this.isCollapsed,
    required this.isCompact,
    required this.onPressed,
  });

  final bool isCollapsed;
  final bool isCompact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = isCollapsed ? 'Expand sidebar' : 'Collapse sidebar';
    final icon = Icon(
      isCollapsed
          ? Icons.keyboard_double_arrow_right
          : Icons.keyboard_double_arrow_left,
      size: 20,
    );
    if (isCompact) {
      return Tooltip(
        message: label,
        child: ListTile(onTap: onPressed, title: icon),
      );
    }
    return Tooltip(
      message: label,
      child: ListTile(
        onTap: onPressed,
        leading: icon,
        minLeadingWidth: 20,
        title: Text(
          'Collapse',
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.clip,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    const message = 'Runs entirely on this device. Works offline.';
    if (isCompact) {
      return const Tooltip(
        message: message,
        child: Center(
          child: ToneIcon(
            icon: Icons.shield_outlined,
            tone: StatusTone.success,
            size: 32,
          ),
        ),
      );
    }
    return const Tooltip(
      message: message,
      child: Align(
        alignment: Alignment.centerLeft,
        child: StatusPill(
          label: 'On-device · Offline',
          tone: StatusTone.success,
          icon: Icons.shield_outlined,
        ),
      ),
    );
  }
}
