import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/config/supabase_config.dart';
import '../../data/auth_service.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'staff_google_login.dart';

class AuthCallbackHandlerScreen extends StatefulWidget {
  const AuthCallbackHandlerScreen({super.key});

  @override
  State<AuthCallbackHandlerScreen> createState() =>
      _AuthCallbackHandlerScreenState();
}

class _AuthCallbackHandlerScreenState
    extends State<AuthCallbackHandlerScreen> {
  StreamSubscription<AuthState>? _sub;

  @override
  void initState() {
    super.initState();
    _listenAndRedirect();
  }

  void _listenAndRedirect() {
    final client = SupabaseConfig.client;
    if (client != null) {
      if (client.auth.currentUser != null) {
        _navigateWithUser(client.auth.currentUser!);
        return;
      }

      _sub = client.auth.onAuthStateChange.listen((data) {
        if (data.session != null) {
          _navigateWithUser(data.session!.user);
        }
      });
    }

    // Safety fallback: if not navigated after 1500ms, proceed
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      final user = SupabaseConfig.client?.auth.currentUser;
      if (user != null) {
        _navigateWithUser(user);
      } else {
        context.go('/login');
      }
    });
  }

  Future<void> _navigateWithUser(User user) async {
    _sub?.cancel();
    if (!mounted) return;
    final name = user.userMetadata?['full_name'] as String? ??
        user.userMetadata?['name'] as String? ??
        user.email?.split('@').first ?? 'Student';
    final cubit = context.read<AcademicProfileCubit>();
    cubit.updateStudentName(name);
    // Role: account metadata first, then the role tab chosen before Google.
    var role = SupabaseConfig.normalizeRole(
        user.appMetadata['role']?.toString() ??
            user.userMetadata?['role']?.toString());
    if (role == 'Student') {
      role = SupabaseConfig.normalizeRole(await StaffGoogleLogin.requested());
    }
    if (!mounted) return;
    if (role == 'Admin' || role == 'Advisor') {
      final ok = await StaffGoogleLogin.challenge(context, role);
      if (!mounted) return;
      if (!ok) { await AuthService().signOut(); if (mounted) context.go('/login'); return; }
      SupabaseConfig.sessionRole = role;
      StaffGoogleLogin.verifiedSession = '${user.id}/${user.lastSignInAt}';
      await StaffGoogleLogin.clear();
      if (!mounted) return;
      SupabaseConfig.client?.auth
          .updateUser(UserAttributes(data: {'role': role}))
          .then((_) {}, onError: (_) {});
      context.go(role == 'Admin' ? '/admin-dashboard' : '/advisor-dashboard');
      return;
    }
    await cubit.loadSavedProfile();
    if (!mounted) return;
    final profile = cubit.state;
    context.go(profile.hasCompletedSetup ? '/analytics' : '/academic-setup');
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primaryRoyalBlue),
            SizedBox(height: 16),
            Text(
              'Completing Google sign in...',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryNavyDeep,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

