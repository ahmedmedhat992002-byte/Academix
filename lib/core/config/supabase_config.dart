import 'package:flutter/foundation.dart';
import '../services/shared_demo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Configuration and initialization manager for Supabase Backend.
///
/// To connect your live Supabase project:
/// 1. Open your project on https://supabase.com/dashboard
/// 2. Navigate to Project Settings -> API
/// 3. Copy the "Project URL" and the "anon public" API Key
/// 4. Paste them into [supabaseUrl] and [supabaseAnonKey] below.
class SupabaseConfig {
  static String supabaseUrl = const String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://bgvqtfbtdjkblqtzwigh.supabase.co',
  );
  static String supabaseAnonKey = const String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_32tWyW8ty7jYKRbQ7m_HYA_MKIedN4x',
  );

  /// Role verified this session (staff access code passed). Google and
  /// older accounts carry no role metadata, so without this the router
  /// guard bounced Admin/Advisor back to the student login flow.
  /// Persisted (tied to the user id) so closing and reopening the app
  /// keeps the user signed in on their role's home screen; only an
  /// explicit sign-out clears it.
  static const _sessionRoleKey = 'persisted_session_role';
  static const _sessionRoleUserKey = 'persisted_session_role_user';
  static String? _sessionRole;
  static String? get sessionRole => _sessionRole;
  static set sessionRole(String? value) {
    _sessionRole = value;
    _persistSessionRole(value);
  }

  static Future<void> _persistSessionRole(String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = client?.auth.currentUser?.id;
      if (value == null || userId == null) {
        await prefs.remove(_sessionRoleKey);
        await prefs.remove(_sessionRoleUserKey);
      } else {
        await prefs.setString(_sessionRoleKey, normalizeRole(value));
        await prefs.setString(_sessionRoleUserKey, userId);
      }
    } catch (_) {}
  }

  static Future<void> _restoreSessionRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = client?.auth.currentUser?.id;
      if (userId != null &&
          prefs.getString(_sessionRoleUserKey) == userId) {
        _sessionRole = prefs.getString(_sessionRoleKey);
      }
    } catch (_) {}
  }

  static String get role {
    if (sessionRole != null) return normalizeRole(sessionRole);
    final user = client?.auth.currentUser;
    final raw = user?.appMetadata['role']?.toString() ??
        user?.userMetadata?['role']?.toString() ??
        'Student';
    return normalizeRole(raw);
  }

  static String normalizeRole(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'admin':
      case 'administrator':
        return 'Admin';
      case 'advisor':
      case 'adviser':
        return 'Advisor';
      default:
        return 'Student';
    }
  }

  static bool? _forceDemo;
  static bool get demo =>
      _forceDemo ??
      (const bool.fromEnvironment('ACADMIX_DEMO') || SharedDemo.enabled);
  static set demo(bool value) => _forceDemo = value;

  static bool get isConfigured =>
      supabaseUrl != 'https://your-project.supabase.co' &&
      supabaseAnonKey != 'your-anon-key' &&
      supabaseUrl.startsWith('https://') &&
      supabaseAnonKey.isNotEmpty;

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  /// Initializes the Supabase client safely.
  static Future<void> init({String? customUrl, String? customKey}) async {
    if (demo) return;
    if (customUrl != null && customUrl.trim().isNotEmpty) {
      supabaseUrl = customUrl.trim();
    }
    if (customKey != null && customKey.trim().isNotEmpty) {
      supabaseAnonKey = customKey.trim();
    }

    if (!isConfigured) {
      debugPrint(
        '[SupabaseConfig] Authentication service has not been configured.',
      );
      return;
    }

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
      _initialized = true;
      await _restoreSessionRole();
      debugPrint(
        '[SupabaseConfig] Supabase successfully initialized with URL: $supabaseUrl',
      );
    } catch (e) {
      debugPrint('[SupabaseConfig] Error initializing Supabase: $e');
    }
  }

  static SupabaseClient? get client {
    if (_initialized) {
      try {
        return Supabase.instance.client;
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
