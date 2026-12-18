import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';

class AuthResult {
  final bool isSuccess;
  final String? errorMessage;
  final String? email;
  final String? displayName;
  final String? userId;

  const AuthResult({
    required this.isSuccess,
    this.errorMessage,
    this.email,
    this.displayName,
    this.userId,
  });

  factory AuthResult.success({
    required String email,
    String? displayName,
    String? userId,
  }) {
    return AuthResult(
      isSuccess: true,
      email: email,
      displayName: displayName,
      userId: userId,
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
        if (user != null) {
          final name =
              user.userMetadata?['full_name'] as String? ??
              cleanEmail.split('@').first;
          return AuthResult.success(
            email: user.email ?? cleanEmail,
            displayName: name,
            userId: user.id,
          );
        }
        return AuthResult.failure('User session not created.');
      } on AuthException catch (e) {
        return AuthResult.failure(e.message);
      } catch (e) {
        return AuthResult.failure('Authentication error: $e');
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
    final isGoogleDomain =
        cleanEmail.endsWith('@gmail.com') ||
        cleanEmail.endsWith('@googlemail.com') ||
        cleanEmail.endsWith('@eelu.edu.eg') ||
        cleanEmail.endsWith('.eelu.edu.eg');

    if (!isGoogleDomain) {
      return AuthResult.failure(
        'Registration rejected: Only authentic Google accounts (@gmail.com) are accepted.',
      );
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
          return AuthResult.success(
            email: user.email ?? cleanEmail,
            displayName: fullName ?? cleanEmail.split('@').first,
            userId: user.id,
          );
        }
        return AuthResult.failure('Failed to complete registration.');
      } on AuthException catch (e) {
        return AuthResult.failure(e.message);
      } catch (e) {
        return AuthResult.failure('Registration error: $e');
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
        return AuthResult.failure(e.message);
      } catch (e) {
        return AuthResult.failure('Google sign-in error: $e');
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

  /// Sign In with Apple OAuth
  Future<AuthResult> signInWithApple() async {
    if (isLiveSupabase) {
      try {
        final success = await _client!.auth.signInWithOAuth(
          OAuthProvider.apple,
          redirectTo: kIsWeb
              ? Uri.base.resolve(Uri.base.path).toString()
              : 'io.supabase.acadmix://login-callback/',
        );
        if (success) {
          final user = _client!.auth.currentUser;
          return AuthResult.success(
            email: user?.email ?? 'student@eelu.edu.eg',
            displayName:
                user?.userMetadata?['full_name'] as String? ?? 'Apple Student',
            userId: user?.id,
          );
        }
        return AuthResult.failure('Apple sign-in flow was cancelled.');
      } on AuthException catch (e) {
        return AuthResult.failure(e.message);
      } catch (e) {
        return AuthResult.failure('Apple sign-in error: $e');
      }
    } else {
      if (!SupabaseConfig.demo) {
        return AuthResult.failure('Authentication service unavailable.');
      }
      await Future.delayed(const Duration(milliseconds: 100));
      return AuthResult.success(
        email: 'apple.student@eelu.edu.eg',
        displayName: 'Apple Student',
        userId: 'apple_eelu_student',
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
        return AuthResult.failure(e.message);
      } catch (e) {
        return AuthResult.failure('Password reset error: $e');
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
        return AuthResult.failure(e.message);
      } catch (e) {
        return AuthResult.failure('Error updating password: $e');
      }
    }
    return AuthResult.failure('Authentication service unavailable.');
  }

  /// Sign Out
  Future<void> signOut() async {
    if (isLiveSupabase) {
      try {
        await _client!.auth.signOut(scope: SignOutScope.local);
      } catch (e) {
        debugPrint('[AuthService] Local sign out error: $e');
      }
      try {
        await _client!.auth.signOut();
      } catch (e) {
        debugPrint('[AuthService] Global sign out error: $e');
      }
    }
  }
}
