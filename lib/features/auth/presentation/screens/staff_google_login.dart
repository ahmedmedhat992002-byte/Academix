import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/localization/app_localizations.dart';

class StaffGoogleLogin {
  static const _key = 'google_login_requested_role';
  static String? verifiedSession;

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
                  final prefix = admin ? 'ADM' : 'ADV';
                  final value = code.trim().toUpperCase();
                  final accepted = verify == null
                      ? value == (admin ? '112233' : '445566') ||
                          value == 'EELU-$prefix-2026' ||
                          value == '${prefix}2026'
                      : await verify(value);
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
