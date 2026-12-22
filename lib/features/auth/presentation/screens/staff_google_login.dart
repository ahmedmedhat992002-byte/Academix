import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/localization/app_localizations.dart';

class StaffGoogleLogin {
  static const _key = 'google_login_requested_role';
  static const _verifiedKey = 'staff_verified_session';
  static String? _verifiedSession;

  /// Staff access-code verification for the current Supabase session.
  /// Persisted so reopening the app does not ask for the code again;
  /// cleared on explicit sign-out and when a new Google login starts.
  static String? get verifiedSession => _verifiedSession;
  static set verifiedSession(String? value) {
    _verifiedSession = value;
    _persistVerified(value);
  }

  static Future<void> _persistVerified(String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null) {
        await prefs.remove(_verifiedKey);
      } else {
        await prefs.setString(_verifiedKey, value);
      }
    } catch (_) {}
  }

  static Future<void> restoreVerifiedSession() async {
    try {
      _verifiedSession =
          (await SharedPreferences.getInstance()).getString(_verifiedKey);
    } catch (_) {}
  }

  /// Normalizes staff-code input before comparison.
  ///
  /// Arabic-Indic digits (٠١٢٣٤٥٦٧٨٩) and Eastern Arabic/Persian digits
  /// (۰۱۲۳۴۵۶۷۸۹) become ASCII digits, so the keyboard layout used to type
  /// a numeric code does not change whether it is accepted.
  static String normalizeAccessCode(String input) {
    final buffer = StringBuffer();
    for (final rune in input.trim().runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString().toUpperCase();
  }

  static bool isAcceptedAccessCode(String input, {required bool admin}) {
    final prefix = admin ? 'ADM' : 'ADV';
    final value = normalizeAccessCode(input);
    return value == (admin ? '112233' : '445566') ||
        value == 'ACADEMIX-$prefix-2026' ||
        value == '${prefix}2026';
  }

  static Future<void> remember(String role) async {
    verifiedSession = null;
    await (await SharedPreferences.getInstance()).setString(_key, role);
  }

  static Future<String?> requested() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  static Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(_key);
  }

  static Future<bool> challenge(
    BuildContext context,
    String role, {
    Future<bool> Function(String)? verify,
  }) async {
    final arabic = AppStrings.of(context).isArabic;
    final admin = role == 'Admin';
    final title = arabic
        ? (admin ? 'كود الأدمن' : 'كود المرشد الأكاديمي')
        : '$role access code';
    var code = '';
    String? error;
    var busy = false;
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, update) {
              Future<void> submit() async {
                if (busy) return;
                update(() {
                  busy = true;
                  error = null;
                });
                try {
                  final value = normalizeAccessCode(code);
                  var accepted = verify == null
                      ? isAcceptedAccessCode(value, admin: admin)
                      : await verify(value);
                  if (!ctx.mounted) return;
                  if (accepted && verify == null && !SupabaseConfig.demo) {
                    final client = SupabaseConfig.client;
                    if (client == null || client.auth.currentUser == null) {
                      update(() {
                        busy = false;
                        error = arabic
                            ? 'يجب تسجيل الدخول أولاً قبل تفعيل صلاحية الكادر.'
                            : 'Sign in first before claiming a staff role.';
                      });
                      return;
                    }
                    try {
                      await client.rpc(
                        'claim_staff_role',
                        params: {'code': value, 'role': role},
                      );
                      await client.auth.refreshSession();
                      final claimed = SupabaseConfig.normalizeRole(
                        client.auth.currentUser?.appMetadata['role']
                            ?.toString(),
                      );
                      if (claimed != role) {
                        accepted = false;
                      }
                    } catch (_) {
                      if (!ctx.mounted) return;
                      update(() {
                        busy = false;
                        error = arabic
                            ? 'تعذّر تفعيل صلاحية ($role) على الخادم. تأكد من الكود وتطبيق تحديثات قاعدة البيانات.'
                            : 'Could not verify $role access on the server. Check the code and database migrations.';
                      });
                      return;
                    }
                  }
                  if (!ctx.mounted) return;
                  if (accepted) {
                    Navigator.pop(ctx, true);
                  } else {
                    update(() {
                      busy = false;
                      error = arabic ? 'الكود غير صحيح' : 'Incorrect code';
                    });
                  }
                } catch (_) {
                  if (ctx.mounted) {
                    update(() {
                      busy = false;
                      error = arabic
                          ? 'تعذّر التحقق من الكود. حاول مرة أخرى.'
                          : 'Could not verify the code. Try again.';
                    });
                  }
                }
              }

              return AlertDialog(
                title: Text(title),
                content: TextField(
                  autofocus: true,
                  obscureText: true,
                  onChanged: (value) => code = value,
                  onSubmitted: (_) => submit(),
                  decoration: InputDecoration(errorText: error),
                ),
                actions: [
                  TextButton(
                    onPressed: busy ? null : () => Navigator.pop(ctx, false),
                    child: Text(arabic ? 'إلغاء' : 'Cancel'),
                  ),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(arabic ? 'دخول' : 'Sign in'),
                  ),
                ],
              );
            },
          ),
        ) ??
        false;
  }
}
