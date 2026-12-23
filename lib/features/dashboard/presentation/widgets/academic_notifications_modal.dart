import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/notifications_service.dart';

class AcademicNotificationsModal extends StatefulWidget {
  const AcademicNotificationsModal({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AcademicNotificationsModal(),
    );
  }

  @override
  State<AcademicNotificationsModal> createState() =>
      _AcademicNotificationsModalState();
}

class _AcademicNotificationsModalState
    extends State<AcademicNotificationsModal> {
  List<AcademicNotification> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final list = await NotificationsService.instance.getNotifications();
    if (mounted) {
      setState(() {
        _notifications = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    await NotificationsService.instance.markAllAsRead();
    await _load();
  }

  String _formatAgo(DateTime dt, bool ar) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return ar ? 'منذ ${diff.inMinutes} دقيقة' : '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return ar ? 'منذ ${diff.inHours} ساعة' : '${diff.inHours}h ago';
    } else {
      return ar ? 'منذ ${diff.inDays} يوم' : '${diff.inDays}d ago';
    }
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.approval:
        return Icons.check_circle_outline_rounded;
      case NotificationType.grade:
        return Icons.grade_outlined;
      case NotificationType.warning:
        return Icons.warning_amber_rounded;
      case NotificationType.deadline:
        return Icons.timer_outlined;
      case NotificationType.general:
        return Icons.notifications_none_rounded;
    }
  }

  Color _colorForType(NotificationType type) {
    switch (type) {
      case NotificationType.approval:
        return AppColors.emeraldGreen;
      case NotificationType.grade:
        return const Color(0xFF2563EB);
      case NotificationType.warning:
        return AppColors.destructiveRed;
      case NotificationType.deadline:
        return AppColors.warningAmber;
      case NotificationType.general:
        return AppColors.primaryRoyalBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ar = s.isArabic;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusModal),
        ),
      ),
      child: Column(
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.notifications_active_rounded,
                            color: AppColors.primaryRoyalBlue,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          ar ? 'مركز الإشعارات الأكاديمية' : 'Notifications',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                      ],
                    ),
                    if (_notifications.any((n) => !n.isRead))
                      TextButton.icon(
                        onPressed: _markAllRead,
                        icon: const Icon(
                          Icons.done_all_rounded,
                          size: 16,
                          color: AppColors.primaryRoyalBlue,
                        ),
                        label: Text(
                          ar ? 'تحديد الكل كمقروء' : 'Mark all read',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryRoyalBlue,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Notifications List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryRoyalBlue,
                    ),
                  )
                : _notifications.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.notifications_off_outlined,
                                size: 44,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                ar
                                    ? 'لا توجد إشعارات جديدة'
                                    : 'No Notifications Yet',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final notif = _notifications[i];
                          final color = _colorForType(notif.type);
                          final icon = _iconForType(notif.type);

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: notif.isRead
                                  ? Colors.white
                                  : AppColors.scaffoldBackground,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: notif.isRead
                                    ? const Color(0xFFE2E8F0)
                                    : color.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(icon, color: color, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              ar
                                                  ? notif.titleAr
                                                  : notif.titleEn,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: notif.isRead
                                                    ? FontWeight.w600
                                                    : FontWeight.bold,
                                                color: AppColors.textMain,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            _formatAgo(notif.timestamp, ar),
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        ar
                                            ? notif.messageAr
                                            : notif.messageEn,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textMuted,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!notif.isRead) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
