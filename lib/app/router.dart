import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/chat/chat_screen.dart';
import '../features/documents/documents_screen.dart';
import '../features/model_management/settings_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../services/storage/app_preferences.dart';
import '../shared/widgets/app_shell.dart';

abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const chat = '/chat';
  static const documents = '/documents';
  static const settings = '/settings';
}

final routerProvider = Provider<GoRouter>((ref) {
  final preferences = ref.watch(appPreferencesProvider);
  final router = GoRouter(
    initialLocation: AppRoutes.chat,
    redirect: (context, state) {
      final isOnboarding = state.matchedLocation == AppRoutes.onboarding;
      final isComplete = preferences.isOnboardingComplete;
      if (!isComplete && !isOnboarding) return AppRoutes.onboarding;
      if (isComplete && isOnboarding) return AppRoutes.chat;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chat,
                builder: (context, state) => const ChatScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.documents,
                builder: (context, state) => const DocumentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
