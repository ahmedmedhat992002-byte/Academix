import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';

/// On-device audit trail for Admin/Adviser decisions.
///
/// Events are append-only locally. This is a local record for review and
/// CSV export; it is not a server-side guarantee.
class AuditLogService {
  AuditLogService._();
  static final AuditLogService instance = AuditLogService._();

  /// Same key the registration audit already used, so existing events are
  /// preserved and shown together with newer decision events.
  static const storageKey = 'registration_audit_events_db';

  Future<void> append(Map<String, dynamic> event) async {
    final prefs = await SharedPreferences.getInstance();
    final events = await readAll(prefs: prefs);
    events.add({...event, 'occurred_at': DateTime.now().toIso8601String()});
    final ok = await prefs.setString(storageKey, jsonEncode(events));
    if (!ok) {
      throw StateError('Could not save the audit event on this device.');
    }
  }

  Future<List<Map<String, dynamic>>> readAll({SharedPreferences? prefs}) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    final raw = store.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Stored audit events are not a list.');
      }
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (error, stack) {
      AppLogger.error('audit.load', error, stack);
      rethrow;
    }
  }
}
