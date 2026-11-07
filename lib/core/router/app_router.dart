import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/screens/auth_callback_screen.dart';
import '../../features/auth/presentation/screens/signin_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/recommendations/presentation/screens/recommendations_hub_screen.dart';
import '../../features/about/presentation/screens/about_project_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/onboarding/presentation/screens/academic_setup_screen.dart';
import '../../shared/widgets/main_scaffold_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    errorBuilder: (context, state) {
      if (state.uri.path.contains('login-callback') ||
          state.uri.path.contains('callback')) {
        return const AuthCallbackHandlerScreen();
      }
      return const SignInScreen();
    },
    routes: [
      // Auth Screen (Standalone)
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const SignInScreen(),
      ),

      // Auth Deep Link Callback Route for Supabase OAuth (Google/Apple)
      GoRoute(
        path: '/login-callback',
        name: 'login-callback',
        builder: (context, state) => const AuthCallbackHandlerScreen(),
      ),

      // Academic Setup & Onboarding Wizard (Standalone)
      GoRoute(
        path: '/academic-setup',
        name: 'academic-setup',
        builder: (context, state) => const AcademicSetupScreen(),
      ),

      // Stateful Shell Route for Bottom Navigation Bar
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainScaffoldShell(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Analytics Dashboard
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                name: 'analytics',
                builder: (context, state) =>
                    const AcademicAnalyticsDashboardScreen(),
              ),
            ],
          ),

          // Branch 1: Recommendations Hub
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/hub',
                name: 'hub',
                builder: (context, state) =>
                    const AcademicRecommendationsHubScreen(),
              ),
            ],
          ),

          // Branch 2: About Project & Team
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/about',
                name: 'about',
                builder: (context, state) => const AboutUsProjectScreen(),
              ),
            ],
          ),

          // Branch 3: Profile & Settings
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: 'profile',
                builder: (context, state) =>
                    const ProfileAndSignOutScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
