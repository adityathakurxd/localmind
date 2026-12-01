import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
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

class Sidebar extends StatelessWidget {
  const Sidebar({
    required this.selectedIndex,
    required this.isCompact,
    required this.onDestinationSelected,
    super.key,
  });

  final int selectedIndex;
  final bool isCompact;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sidebar,
      child: Container(
        width: isCompact
            ? AppConstants.compactSidebarWidth
            : AppConstants.sidebarWidth,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Brand(isCompact: isCompact),
            const SizedBox(height: 24),
            for (final (index, destination) in sidebarDestinations.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: _SidebarItem(
                  destination: destination,
                  isSelected: index == selectedIndex,
                  isCompact: isCompact,
                  onTap: () => onDestinationSelected(index),
                ),
              ),
            const Spacer(),
            _OfflineBadge(isCompact: isCompact),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    if (isCompact) return const Center(child: BrandSymbol(size: 36));
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(left: 4),
        child: BrandWordmark(height: 30),
      ),
    );
  }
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
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
