import 'package:flutter/foundation.dart';

import '../repositories/notifications_repository.dart';

enum NotificationType { grade, warning, approval, deadline, general }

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
  static final ValueNotifier<DateTime> notificationsNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  NotificationsService._({NotificationsRepository? repository})
    : _repository =
          repository ?? const SharedPreferencesNotificationsRepository();

  static final NotificationsService instance = NotificationsService._();

  /// Test/custom-storage constructor. Production code uses [instance],
  /// which persists on-device only until a server sync is approved.
  factory NotificationsService.withRepository(
    NotificationsRepository repository,
  ) => NotificationsService._(repository: repository);

  final NotificationsRepository _repository;

  Future<List<AcademicNotification>> getNotifications() =>
      _repository.loadAll();

  Future<void> addNotification(AcademicNotification notification) async {
    final list = await getNotifications();
    list.insert(0, notification);
    await saveNotifications(list);
  }

  Future<void> saveNotifications(List<AcademicNotification> list) async {
    await _repository.saveAll(list);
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
