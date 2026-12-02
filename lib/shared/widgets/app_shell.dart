import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import 'sidebar.dart';

class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isNarrow =
        MediaQuery.sizeOf(context).width <
        AppConstants.compactSidebarBreakpoint;
    final userCollapsed = ref.watch(sidebarCollapsedProvider);

    return Scaffold(
      body: Row(
        children: [
          Sidebar(
            selectedIndex: navigationShell.currentIndex,
            isCollapsed: isNarrow || userCollapsed,
            onToggle: isNarrow
                ? null
                : ref.read(sidebarCollapsedProvider.notifier).toggle,
            onDestinationSelected: (index) => navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            ),
          ),
          const VerticalDivider(),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
