import 'dart:async';
import 'package:flutter/material.dart';
import '../../features/auth/presentation/screens/staff_google_login.dart';
import '../config/supabase_config.dart';
import '../services/shared_demo.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/advisor/presentation/screens/advisor_dashboard_screen.dart';
import '../../features/auth/presentation/screens/auth_callback_screen.dart';
import '../../features/auth/presentation/screens/signin_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/recommendations/presentation/screens/recommendations_hub_screen.dart';
import '../../features/about/presentation/screens/about_project_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/onboarding/presentation/screens/academic_setup_screen.dart';
import '../../shared/widgets/main_scaffold_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

class AppRouter {
  AppRouter._();

  /// Where a signed-in user lands, by role. Students go to analytics;
  /// the shell gates incomplete profiles to academic setup.
  static String homeForRole(String role) => switch (role) {
        'Admin' => '/admin-dashboard',
        'Advisor' => '/advisor-dashboard',
        _ => '/analytics',
      };

  static String get _home => homeForRole(SupabaseConfig.role);
  static bool get _signedIn =>
      SupabaseConfig.client?.auth.currentSession != null;

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    refreshListenable: _AuthRefresh(),
    redirect: (context, state) {
      final path = state.uri.path;
      if (state.uri.scheme == 'io.supabase.acadmix' &&
          state.uri.host == 'login-callback') {
        return '/login-callback';
      }
      if (SharedDemo.enabled && SharedDemo.role != null) {
        final target = SharedDemo.role == 'Advisor'
            ? '/advisor-dashboard'
            : '/analytics';
        if (path == '/login') return target;
        if (path == '/admin-dashboard' ||
            (path == '/advisor-dashboard' && SharedDemo.role != 'Advisor')) {
          return target;
        }
        return null;
      }
      if (SupabaseConfig.demo) return null;
      if (path.contains('callback') ||
          state.uri.host.contains('callback')) {
        return null;
      }
      // A persisted session survives closing the app: never send a
      // signed-in user back to the login screen. Only explicit
      // sign-out ends the session.
      if (path == '/login' || path == '/') {
        return _signedIn ? _home : (path == '/' ? '/login' : null);
      }
      if (!_signedIn) return '/login';
      // Wrong-role dashboard: send the user to their own home, not to
      // login (which bounced straight back and looked like a logout).
      if (path == '/admin-dashboard' && SupabaseConfig.role != 'Admin') {
        return _home;
      }
      if (path == '/advisor-dashboard' && SupabaseConfig.role != 'Advisor') {
        return _home;
      }
      final user = SupabaseConfig.client?.auth.currentUser;
      final serverRole = SupabaseConfig.normalizeRole(
        user?.appMetadata['role']?.toString(),
      );
      if ((path == '/admin-dashboard' || path == '/advisor-dashboard') &&
          user != null &&
          user.appMetadata['provider'] == 'google' &&
          serverRole != SupabaseConfig.role &&
          StaffGoogleLogin.verifiedSession != '${user.id}/${user.lastSignInAt}') {
        return '/login-callback';
      }
      return null;
    },
    initialLocation: _signedIn ? _home : '/login',
    errorBuilder: (context, state) {
      final uriString = state.uri.toString();
      if (uriString.contains('login-callback') ||
          uriString.contains('callback') ||
          state.uri.host.contains('login-callback') ||
          state.uri.host.contains('callback')) {
        return const AuthCallbackHandlerScreen();
      }
      return const SignInScreen();
    },
    routes: [
      // Root Route redirect
      GoRoute(path: '/', name: 'root', redirect: (context, state) => _signedIn ? _home : '/login'),

      // Auth Screen (Standalone)
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const SignInScreen(),
      ),

      // Auth Deep Link Callback Route for Supabase OAuth (Google)
      GoRoute(
        path: '/login-callback',
        name: 'login-callback',
        builder: (context, state) => const AuthCallbackHandlerScreen(),
      ),

      // Academic Setup & Onboarding Wizard (Standalone)
      GoRoute(
        path: '/academic-setup',
        name: 'academic-setup',
        builder: (context, state) => AcademicSetupScreen(
          reviewCourse: state.uri.queryParameters['review'],
          replacement: state.uri.queryParameters['replacement'],
        ),
      ),

      // Advisor Dashboard Portal (Standalone)
      GoRoute(
        path: '/advisor-dashboard',
        name: 'advisor-dashboard',
        builder: (context, state) => const AdvisorDashboardScreen(),
      ),

      // Admin Dashboard Portal (Standalone)
      GoRoute(
        path: '/admin-dashboard',
        name: 'admin-dashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),

      // Settings Screen (Standalone)
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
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
                builder: (context, state) => const ProfileAndSignOutScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}


/// Re-evaluates redirects whenever the auth session changes, so a
/// restored/refreshed session is honoured immediately instead of the
/// router keeping a stale signed-out decision.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh() {
    _sub = SupabaseConfig.client?.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }
  StreamSubscription<dynamic>? _sub;
  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
