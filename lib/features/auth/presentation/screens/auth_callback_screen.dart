import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'staff_google_login.dart';

class AuthCallbackHandlerScreen extends StatefulWidget {
  const AuthCallbackHandlerScreen({super.key, this.client});

  final SupabaseClient? client;

  @override
  State<AuthCallbackHandlerScreen> createState() =>
      _AuthCallbackHandlerScreenState();
}

class _AuthCallbackHandlerScreenState extends State<AuthCallbackHandlerScreen> {
  StreamSubscription<AuthState>? _sub;
  Timer? _timeout;
  bool _timedOut = false;
  bool _handling = false;
  bool _prompting = false;

  SupabaseClient? get _client => widget.client ?? SupabaseConfig.client;

  @override
  void initState() {
    super.initState();
    _listenAndRedirect();
  }

  void _listenAndRedirect() {
    _sub?.cancel();
    _timeout?.cancel();
    _timedOut = false;
    final client = _client;
    if (client != null) {
      if (client.auth.currentUser != null) {
        _navigateWithUser(client.auth.currentUser!);
        return;
      }

      _sub = client.auth.onAuthStateChange.listen((data) {
        if (data.session != null && mounted) {
          _navigateWithUser(data.session!.user);
        }
      });
    }

    _timeout = Timer(const Duration(seconds: 20), () {
      if (!mounted) return;
      final user = _client?.auth.currentUser;
      if (user != null) {
        _navigateWithUser(user);
      } else {
        setState(() => _timedOut = true);
      }
    });
  }

  Future<void> _navigateWithUser(User user) async {
    if (_handling || !mounted) return;
    _handling = true;
    _sub?.cancel();
    _timeout?.cancel();
    try {
      final name = user.userMetadata?['full_name'] as String? ??
          user.userMetadata?['name'] as String? ??
          user.email?.split('@').first ??
          'Student';
      try {
        context.read<AcademicProfileCubit>().updateStudentName(name);
      } catch (_) {
        // Standalone test widget trees may not mount AcademicProfileCubit.
      }

      final serverRole = SupabaseConfig.normalizeRole(
        user.appMetadata['role']?.toString(),
      );
      var role = serverRole;
      if (role == 'Student') {
        final requested = await StaffGoogleLogin.requested();
        if (requested != null) {
          role = SupabaseConfig.normalizeRole(requested);
        }
      }
      if (!mounted) return;

      if (role == 'Admin' || role == 'Advisor') {
        final sessionTag = '${user.id}/${user.lastSignInAt}';
        final alreadyVerified =
            StaffGoogleLogin.verifiedSession == sessionTag &&
            serverRole == role;
        if (!alreadyVerified && mounted) {
          setState(() => _prompting = true);
        }
        final ok =
            alreadyVerified ||
            await StaffGoogleLogin.challenge(context, role);
        if (!mounted) return;
        setState(() => _prompting = false);
        if (!ok) {
          context.go('/login');
          return;
        }
        SupabaseConfig.sessionRole = role;
        StaffGoogleLogin.verifiedSession = sessionTag;
        await StaffGoogleLogin.clear();
        if (!mounted) return;
        context.go(role == 'Admin' ? '/admin-dashboard' : '/advisor-dashboard');
        return;
      }

      await StaffGoogleLogin.clear();
      SupabaseConfig.sessionRole = 'Student';
      if (!mounted) return;
      try {
        final cubit = context.read<AcademicProfileCubit>();
        await cubit.loadSavedProfile();
        if (!mounted) return;
        final profile = cubit.state;
        context.go(profile.hasCompletedSetup ? '/analytics' : '/academic-setup');
      } catch (_) {
        if (mounted) context.go('/academic-setup');
      }
    } finally {
      _handling = false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Center(
        child: _timedOut
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 40,
                    color: AppColors.destructiveRed,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Could not complete sign in yet.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryNavyDeep,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton(
                        onPressed: () => context.go('/login'),
                        child: const Text('Back to sign in'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: () {
                          final user = _client?.auth.currentUser;
                          if (user != null) {
                            _navigateWithUser(user);
                          } else {
                            setState(() => _timedOut = false);
                            _listenAndRedirect();
                          }
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ],
              )
            : _prompting
            ? const SizedBox.shrink()
            : const Column(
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
