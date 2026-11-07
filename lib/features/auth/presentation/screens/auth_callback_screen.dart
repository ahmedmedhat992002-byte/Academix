import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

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
        final profile = context.read<AcademicProfileCubit>().state;
        if (!profile.hasCompletedSetup) {
          context.go('/academic-setup');
        } else {
          context.go('/analytics');
        }
      }
    });
  }

  Future<void> _navigateWithUser(User user) async {
    _sub?.cancel();
    if (!mounted) return;

    final email = user.email ?? 'student@eelu.edu.eg';
    final name = user.userMetadata?['full_name'] as String? ??
        user.userMetadata?['name'] as String? ??
        user.email?.split('@').first ??
        'Student';

    final cubit = context.read<AcademicProfileCubit>();
    try {
      final prefs = await SharedPreferences.getInstance();
      final registeredList = prefs.getStringList('registered_students_emails') ?? [];
      final isFlagged = prefs.getBool('is_registered_${email.toLowerCase()}') ?? false;
      final isRegistered = registeredList.contains(email.toLowerCase()) ||
          isFlagged ||
          cubit.state.studentId.trim().isNotEmpty;

      if (!isRegistered) {
        if (!mounted) return;
        context.go('/signin');
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    cubit.updateStudentName(name);

    final profile = cubit.state;
    if (!profile.hasCompletedSetup) {
      context.go('/academic-setup');
    } else {
      context.go('/analytics');
    }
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

