import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/utils/friendly_error.dart';
import '../presentation/screens/staff_google_login.dart';

class AuthResult {
  final bool isSuccess;
  final String? errorMessage;
  final String? email;
  final String? displayName;
  final String? userId;
  final String role;

  const AuthResult({
    required this.isSuccess,
    this.errorMessage,
    this.email,
    this.displayName,
    this.userId,
    this.role = 'Student',
  });

  factory AuthResult.success({
    required String email,
    String? displayName,
    String? userId,
    String role = 'Student',
  }) {
    return AuthResult(
      isSuccess: true,
      email: email,
      displayName: displayName,
      userId: userId,
      role: SupabaseConfig.normalizeRole(role),
    );
  }

  factory AuthResult.failure(String message) {
    return AuthResult(isSuccess: false, errorMessage: message);
  }
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  SupabaseClient? get _client => SupabaseConfig.client;

  bool get isLiveSupabase => SupabaseConfig.isInitialized && _client != null;

  User? get currentSupabaseUser => _client?.auth.currentUser;

  /// Sign in with Email and Password
  Future<AuthResult> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (isLiveSupabase) {
      try {
        final response = await _client!.auth.signInWithPassword(
          email: cleanEmail,
          password: password,
        );
        final user = response.user;
        if (user != null && response.session != null) {
          // Only adopt a role the account actually carries. Defaulting
          // to Student here clobbered a persisted verified staff role
          // before the sign-in screen could resolve the chosen role.
          final metadataRole = user.appMetadata['role']?.toString() ??
              user.userMetadata?['role']?.toString();
          if (metadataRole != null) {
            SupabaseConfig.sessionRole = metadataRole;
          }
          final name =
              user.userMetadata?['full_name'] as String? ??
              cleanEmail.split('@').first;
          return AuthResult.success(
            email: user.email ?? cleanEmail,
            displayName: name,
            userId: user.id,
            role: user.appMetadata['role']?.toString() ??
                user.userMetadata?['role']?.toString() ??
                'Student',
          );
        }
        return AuthResult.failure('User session not created.');
      } on AuthException catch (e) {
        return AuthResult.failure(friendlyError(e));
      } catch (e) {
        return AuthResult.failure(friendlyError(e));
      }
    } else {
      if (!SupabaseConfig.demo) {
        return AuthResult.failure('Authentication service unavailable.');
      }
      // Demo / Offline Simulation with university accounts validation
      await Future.delayed(const Duration(milliseconds: 100));
      if (!cleanEmail.contains('@')) {
        return AuthResult.failure(
          'Please enter a valid university email address.',
        );
      }
      final inferredName = cleanEmail.split('@').first.replaceAll('.', ' ');
      final formattedName = inferredName
          .split(' ')
          .map(
            (word) => word.isNotEmpty
                ? '${word[0].toUpperCase()}${word.substring(1)}'
                : '',
          )
          .join(' ');
      return AuthResult.success(
        email: cleanEmail,
        displayName: formattedName.isNotEmpty ? formattedName : 'EELU Student',
        userId: 'usr_${cleanEmail.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}',
      );
    }
  }

  /// Sign Up with Email, Password and Role metadata
  Future<AuthResult> signUpWithEmailPassword({
    required String email,
    required String password,
    String? fullName,
    String role = 'Student',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    // Accept any valid email address; restricting sign-up to Gmail/EELU
    // domains rejected legitimate registrations outright.
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail)) {
      return AuthResult.failure('Please enter a valid email address.');
    }

    if (isLiveSupabase) {
      try {
        final response = await _client!.auth.signUp(
          email: cleanEmail,
          password: password,
          data: {
            'full_name': fullName ?? cleanEmail.split('@').first,
            'role': role,
            'faculty':
                'Faculty of Business Administration & Information Systems',
          },
        );
        final user = response.user;
        if (user != null) {
          // signUp can return a user WITHOUT a session (email already
          // registered, or confirmation pending). Reporting success then
          // routed into the app with no session and the router bounced
          // straight back to login before registration could complete.
          // Establish a real session first; only then succeed.
          if (response.session == null) {
            try {
              final signIn = await _client!.auth.signInWithPassword(
                email: cleanEmail,
                password: password,
              );
              if (signIn.session == null) {
                return AuthResult.failure(
                  'Account created but no session started. Please sign in.',
                );
              }
            } on AuthException {
              return AuthResult.failure(
                'This email is already registered. Please sign in instead.',
              );
            }
          }
          if (_client!.auth.currentSession == null) {
            return AuthResult.failure(
              'Account created but no session started. Please sign in.',
            );
          }
          SupabaseConfig.sessionRole = role;
          return AuthResult.success(
            email: user.email ?? cleanEmail,
            displayName: fullName ?? cleanEmail.split('@').first,
            userId: user.id,
            role: role,
          );
        }
        return AuthResult.failure('Failed to complete registration.');
      } on AuthException catch (e) {
        return AuthResult.failure(friendlyError(e));
      } catch (e) {
        return AuthResult.failure(friendlyError(e));
      }
    } else {
      if (!SupabaseConfig.demo) {
        return AuthResult.failure('Authentication service unavailable.');
      }
      await Future.delayed(const Duration(milliseconds: 100));
      return AuthResult.success(
        email: cleanEmail,
        displayName: fullName ?? 'EELU Student',
        userId: 'demo_user_${DateTime.now().millisecondsSinceEpoch}',
      );
    }
  }

  /// Sign In with Google OAuth
  Future<AuthResult> signInWithGoogle() async {
    if (isLiveSupabase) {
      try {
        final success = await _client!.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kIsWeb ? Uri.base.resolve(Uri.base.path).toString() : 'io.supabase.acadmix://login-callback/',
        );
        if (success) {
          final user = _client!.auth.currentUser;
          return AuthResult.success(
            email: user?.email ?? 'student@eelu.edu.eg',
            displayName:
                user?.userMetadata?['full_name'] as String? ?? 'Google Student',
            userId: user?.id,
          );
        }
        return AuthResult.failure('Google OAuth sign-in flow was cancelled.');
      } on AuthException catch (e) {
        return AuthResult.failure(friendlyError(e));
      } catch (e) {
        return AuthResult.failure(friendlyError(e));
      }
    } else {
      if (!SupabaseConfig.demo) {
        return AuthResult.failure('Authentication service unavailable.');
      }
      await Future.delayed(const Duration(milliseconds: 100));
      return AuthResult.success(
        email: 'student@eelu.edu.eg',
        displayName: 'Google Student',
        userId: 'g_eelu_student',
      );
    }
  }

  /// Reset Password via email
  Future<AuthResult> resetPassword(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (isLiveSupabase) {
      try {
        await _client!.auth.resetPasswordForEmail(
          cleanEmail,
          redirectTo: kIsWeb
              ? Uri.base.resolve(Uri.base.path).toString()
              : 'io.supabase.acadmix://login-callback/',
        );
        return AuthResult.success(email: cleanEmail);
      } on AuthException catch (e) {
        return AuthResult.failure(friendlyError(e));
      } catch (e) {
        return AuthResult.failure(friendlyError(e));
      }
    }
    return AuthResult.failure('Authentication service unavailable.');
  }

  /// Update Password for authenticated user (e.g. following password recovery)
  Future<AuthResult> updateUserPassword(String newPassword) async {
    if (isLiveSupabase) {
      try {
        final response = await _client!.auth.updateUser(
          UserAttributes(password: newPassword),
        );
        if (response.user != null) {
          return AuthResult.success(email: response.user!.email ?? '');
        }
        return AuthResult.failure('Failed to update password.');
      } on AuthException catch (e) {
        return AuthResult.failure(friendlyError(e));
      } catch (e) {
        return AuthResult.failure(friendlyError(e));
      }
    }
    return AuthResult.failure('Authentication service unavailable.');
  }

  /// Sign Out
  Future<void> signOut() async {
    SupabaseConfig.sessionRole = null;
    StaffGoogleLogin.verifiedSession = null;
    if (isLiveSupabase) {
      try {
        await _client!.auth
            .signOut(scope: SignOutScope.local)
            .timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('[AuthService] Local sign out error: $e');
      }
    }
  }
}
