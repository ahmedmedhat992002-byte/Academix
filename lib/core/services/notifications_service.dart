import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum NotificationType {
  grade,
  warning,
  approval,
  deadline,
  general,
}

class AcademicNotification {
  final String id;
  final String titleAr;
  final String titleEn;
  final String messageAr;
  final String messageEn;
  final DateTime timestamp;
  final NotificationType type;
  bool isRead;

  AcademicNotification({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.messageAr,
    required this.messageEn,
    required this.timestamp,
    required this.type,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'messageAr': messageAr,
        'messageEn': messageEn,
        'timestamp': timestamp.toIso8601String(),
        'type': type.name,
        'isRead': isRead,
      };

  factory AcademicNotification.fromJson(Map<String, dynamic> json) {
    return AcademicNotification(
      id: json['id'] ?? '',
      titleAr: json['titleAr'] ?? '',
      titleEn: json['titleEn'] ?? '',
      messageAr: json['messageAr'] ?? '',
      messageEn: json['messageEn'] ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      type: NotificationType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => NotificationType.general,
      ),
      isRead: json['isRead'] == true,
    );
  }
}

class NotificationsService {
  static const String _kNotificationsKey = 'academic_notifications_db';

  static final ValueNotifier<DateTime> notificationsNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  NotificationsService._();
  static final NotificationsService instance = NotificationsService._();

  Future<List<AcademicNotification>> getNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kNotificationsKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> list = jsonDecode(raw);
        return list.map((e) => AcademicNotification.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
    } catch (_) {}

    return [];
  }

  Future<void> addNotification(AcademicNotification notification) async {
    final list = await getNotifications();
    list.insert(0, notification);
    await saveNotifications(list);
  }

  Future<void> saveNotifications(List<AcademicNotification> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(list.map((n) => n.toJson()).toList());
      await prefs.setString(_kNotificationsKey, raw);
    } catch (_) {}
    notificationsNotifier.value = DateTime.now();
  }

  Future<void> markAllAsRead() async {
    final list = await getNotifications();
    for (final n in list) {
      n.isRead = true;
    }
    await saveNotifications(list);
  }

  Future<int> getUnreadCount() async {
    final list = await getNotifications();
    return list.where((n) => !n.isRead).length;
  }
}
