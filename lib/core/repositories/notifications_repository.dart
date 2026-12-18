import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';
import '../services/notifications_service.dart';

/// Storage boundary for in-app notifications.
///
/// The only implementation today is on-device [SharedPreferences]. A future
/// server sync can implement this interface without touching the UI or
/// [NotificationsService]; no server behaviour is implied here.
abstract interface class NotificationsRepository {
  Future<List<AcademicNotification>> loadAll();
  Future<void> saveAll(List<AcademicNotification> notifications);
}

class SharedPreferencesNotificationsRepository
    implements NotificationsRepository {
  const SharedPreferencesNotificationsRepository();

  static const storageKey = 'academic_notifications_db';

  @override
  Future<List<AcademicNotification>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Stored notifications are not a list.');
      }
      return decoded
          .map(
            (e) => AcademicNotification.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } catch (error, stack) {
      AppLogger.error('notifications.load', error, stack);
      rethrow;
    }
  }

  @override
  Future<void> saveAll(List<AcademicNotification> notifications) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(
      storageKey,
      jsonEncode(notifications.map((n) => n.toJson()).toList()),
    );
    if (!ok) {
      throw StateError('Could not save notifications on this device.');
    }
  }
}
