import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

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
    label: 'Models',
    icon: Icons.memory_outlined,
    selectedIcon: Icons.memory,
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
    final logo = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.lock_outline,
        size: 18,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    );

    if (isCompact) return Center(child: logo);

    return Row(
      children: [
        logo,
        const SizedBox(width: 10),
        Text(
          AppConstants.appName,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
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
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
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
    const label = 'Runs fully on this device';
    final icon = Icon(
      Icons.shield_outlined,
      size: 16,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );

    if (isCompact) return Tooltip(message: label, child: icon);

    return Row(
      children: [
        icon,
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
