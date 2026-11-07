import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Configuration and initialization manager for Supabase Backend.
///
/// To connect your live Supabase project:
/// 1. Open your project on https://supabase.com/dashboard
/// 2. Navigate to Project Settings -> API
/// 3. Copy the "Project URL" and the "anon public" API Key
/// 4. Paste them into [supabaseUrl] and [supabaseAnonKey] below.
class SupabaseConfig {
  static String supabaseUrl = 'https://bgvqtfbtdjkblqtzwigh.supabase.co';
  static String supabaseAnonKey = 'sb_publishable_32tWyW8ty7jYKRbQ7m_HYA_MKIedN4x';

  static bool get isConfigured =>
      supabaseUrl != 'https://your-project.supabase.co' &&
      supabaseAnonKey != 'your-anon-key' &&
      supabaseUrl.startsWith('https://') &&
      supabaseAnonKey.isNotEmpty;

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  /// Initializes the Supabase client safely.
  /// If credentials have not been configured yet, the app gracefully falls
  /// back to demo/offline mode without crashing.
  static Future<void> init({String? customUrl, String? customKey}) async {
    if (customUrl != null && customUrl.trim().isNotEmpty) {
      supabaseUrl = customUrl.trim();
    }
    if (customKey != null && customKey.trim().isNotEmpty) {
      supabaseAnonKey = customKey.trim();
    }

    if (!isConfigured) {
      debugPrint(
        '[SupabaseConfig] Running in Demo Mode. To connect real Supabase, update lib/core/config/supabase_config.dart or configure in-app.',
      );
      return;
    }

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
      );
      _initialized = true;
      debugPrint('[SupabaseConfig] Supabase successfully initialized with URL: $supabaseUrl');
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
