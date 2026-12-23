import 'package:flutter/foundation.dart';

import '../config/supabase_config.dart';
import '../logging/app_logger.dart';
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
  final String? targetRoute;
  final String? targetId;

  AcademicNotification({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.messageAr,
    required this.messageEn,
    required this.timestamp,
    required this.type,
    this.isRead = false,
    this.targetRoute,
    this.targetId,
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
    if (targetRoute != null) 'targetRoute': targetRoute,
    if (targetId != null) 'targetId': targetId,
  };

  factory AcademicNotification.fromJson(Map<String, dynamic> json) {
    return AcademicNotification(
      id: json['id']?.toString() ?? '',
      titleAr: json['titleAr']?.toString() ?? json['title_ar']?.toString() ?? '',
      titleEn: json['titleEn']?.toString() ?? json['title_en']?.toString() ?? '',
      messageAr:
          json['messageAr']?.toString() ?? json['message_ar']?.toString() ?? '',
      messageEn:
          json['messageEn']?.toString() ?? json['message_en']?.toString() ?? '',
      timestamp:
          DateTime.tryParse(
            json['timestamp']?.toString() ??
                json['created_at']?.toString() ??
                '',
          ) ??
          DateTime.now(),
      type: NotificationType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => NotificationType.general,
      ),
      isRead: json['isRead'] == true,
      targetRoute:
          json['targetRoute']?.toString() ?? json['target_route']?.toString(),
      targetId:
          json['targetId']?.toString() ?? json['target_id']?.toString(),
    );
  }
}

class NotificationsService {
  static final ValueNotifier<DateTime> notificationsNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  NotificationsService._({
    NotificationsRepository? repository,
    bool useRemote = true,
  }) : _repository =
           repository ?? const SharedPreferencesNotificationsRepository(),
       // ignore: prefer_initializing_formals
       _useRemote = useRemote;

  static final NotificationsService instance = NotificationsService._();

  /// Test/custom-storage constructor. Production code uses [instance].
  factory NotificationsService.withRepository(
    NotificationsRepository repository,
  ) => NotificationsService._(repository: repository, useRemote: false);

  final NotificationsRepository _repository;
  final bool _useRemote;

  bool get _hasLiveSupabase =>
      _useRemote &&
      !SupabaseConfig.demo &&
      SupabaseConfig.client?.auth.currentUser != null;

  Future<List<AcademicNotification>> getNotifications() async {
    if (_hasLiveSupabase) {
      try {
        final client = SupabaseConfig.client!;
        final uid = client.auth.currentUser!.id;
        final rows = await client
            .from('academic_notifications')
            .select()
            .order('created_at', ascending: false)
            .limit(100);
        final reads = await client
            .from('notification_reads')
            .select('notification_id')
            .eq('reader', uid);
        final readIds = {
          for (final r in reads) r['notification_id']?.toString() ?? '',
        };
        final list = rows
            .map((r) {
              final map = Map<String, dynamic>.from(r);
              map['isRead'] = readIds.contains(map['id']?.toString());
              return AcademicNotification.fromJson(map);
            })
            .toList();
        await _repository.saveAll(list);
        return list;
      } catch (error, stack) {
        AppLogger.warning('notifications.remoteLoad', error, stack);
      }
    }
    return _repository.loadAll();
  }

  Future<void> addNotification(
    AcademicNotification notification, {
    String? recipientOwner,
    String targetRole = 'all',
  }) async {
    if (_hasLiveSupabase) {
      final client = SupabaseConfig.client!;
      final baseRow = <String, dynamic>{
        'id': notification.id,
        'recipient': recipientOwner,
        'target_role': recipientOwner != null ? 'student' : targetRole,
        'title_ar': notification.titleAr,
        'title_en': notification.titleEn,
        'message_ar': notification.messageAr,
        'message_en': notification.messageEn,
        'type': notification.type.name,
        'created_at': notification.timestamp.toIso8601String(),
      };
      final withTargets = <String, dynamic>{
        ...baseRow,
        if (notification.targetRoute != null)
          'target_route': notification.targetRoute,
        if (notification.targetId != null) 'target_id': notification.targetId,
      };
      try {
        await client.from('academic_notifications').insert(withTargets);
      } catch (error, stack) {
        if (withTargets.length > baseRow.length) {
          // Fallback when 20261223_notification_targets.sql is not applied yet.
          try {
            await client.from('academic_notifications').insert(baseRow);
          } catch (fallbackError, fallbackStack) {
            AppLogger.warning(
              'notifications.remoteInsert',
              fallbackError,
              fallbackStack,
            );
          }
        } else {
          AppLogger.warning('notifications.remoteInsert', error, stack);
        }
      }
    }

    final list = await _repository.loadAll();
    list.insert(0, notification);
    await _repository.saveAll(list);
    notificationsNotifier.value = DateTime.now();
  }

  Future<void> saveNotifications(List<AcademicNotification> list) async {
    await _repository.saveAll(list);
    notificationsNotifier.value = DateTime.now();
  }

  Future<void> markAsRead(String notificationId) async {
    final list = await getNotifications();
    var changed = false;
    for (final n in list) {
      if (n.id == notificationId && !n.isRead) {
        n.isRead = true;
        changed = true;
      }
    }
    if (!changed) return;

    if (_hasLiveSupabase && notificationId.isNotEmpty) {
      try {
        final client = SupabaseConfig.client!;
        final uid = client.auth.currentUser!.id;
        await client.from('notification_reads').upsert({
          'notification_id': notificationId,
          'reader': uid,
        });
      } catch (error, stack) {
        AppLogger.warning('notifications.markOneRead', error, stack);
      }
    }
    await saveNotifications(list);
  }

  Future<void> markAllAsRead() async {
    final list = await getNotifications();
    if (_hasLiveSupabase) {
      try {
        final client = SupabaseConfig.client!;
        final uid = client.auth.currentUser!.id;
        final unreadIds = list
            .where((n) => !n.isRead && n.id.isNotEmpty)
            .map((n) => {'notification_id': n.id, 'reader': uid})
            .toList();
        if (unreadIds.isNotEmpty) {
          await client.from('notification_reads').upsert(unreadIds);
        }
      } catch (error, stack) {
        AppLogger.warning('notifications.markRead', error, stack);
      }
    }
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
