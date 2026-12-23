import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/notifications_service.dart';
import '../../../../shared/widgets/announcements_board.dart';
import '../../../academic_copilot/presentation/widgets/drop_risk_rescue_modal.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'academic_petitions_modal.dart';
import 'official_exam_schedule_modal.dart';

class AcademicNotificationsModal extends StatefulWidget {
  final NotificationsService? notificationsService;

  const AcademicNotificationsModal({super.key, this.notificationsService});

  static void show(
    BuildContext context, {
    NotificationsService? notificationsService,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AcademicNotificationsModal(
        notificationsService: notificationsService,
      ),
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

  NotificationsService get _service =>
      widget.notificationsService ?? NotificationsService.instance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final list = await _service.getNotifications();
    if (mounted) {
      setState(() {
        _notifications = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    await _service.markAllAsRead();
    await _load();
  }

  Future<void> _openNotification(AcademicNotification notif, bool ar) async {
    if (!notif.isRead) {
      setState(() => notif.isRead = true);
      await _service.markAsRead(notif.id);
    }
    if (!mounted) return;

    final color = _colorForType(notif.type);
    final icon = _iconForType(notif.type);
    final target = _resolveTarget(notif, ar);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (detailCtx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(detailCtx).size.height * 0.78,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusModal),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ar ? notif.titleAr : notif.titleEn,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatExactDate(notif.timestamp),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              SelectableText(
                ar ? notif.messageAr : notif.messageEn,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textMain,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              if (target != null) ...[
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(detailCtx);
                    Navigator.pop(context);
                    target.onOpen();
                  },
                  icon: Icon(target.icon, size: 18),
                  label: Text(target.label),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                onPressed: () => Navigator.pop(detailCtx),
                child: Text(ar ? 'إغلاق' : 'Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _NotificationTarget? _resolveTarget(AcademicNotification notif, bool ar) {
    final route = notif.targetRoute?.trim();
    final combined =
        '${notif.titleAr} ${notif.titleEn} ${notif.messageAr} ${notif.messageEn}'
            .toLowerCase();

    AcademicProfileState? profileState;
    try {
      profileState = context.read<AcademicProfileCubit>().state;
    } catch (_) {}

    if (route == '/recommendations' ||
        notif.type == NotificationType.approval ||
        combined.contains('التسجيل') ||
        combined.contains('اعتماد') ||
        combined.contains('مرفوض') ||
        combined.contains('registration')) {
      return _NotificationTarget(
        label: ar ? 'فتح التسجيل والمقررات' : 'Open Registration & Courses',
        icon: Icons.app_registration_rounded,
        onOpen: () {
          try {
            GoRouter.of(context).go('/recommendations');
          } catch (_) {}
        },
      );
    }

    if (route == '/petitions' ||
        combined.contains('التماس') ||
        combined.contains('تظلم') ||
        combined.contains('petition')) {
      if (profileState != null) {
        return _NotificationTarget(
          label: ar ? 'فتح الالتماسات والتظلمات' : 'Open Petitions',
          icon: Icons.gavel_rounded,
          onOpen: () => AcademicPetitionsModal.show(context, profileState!),
        );
      }
    }

    if (route == '/exams' ||
        notif.type == NotificationType.deadline ||
        combined.contains('امتحان') ||
        combined.contains('جدول') ||
        combined.contains('exam')) {
      return _NotificationTarget(
        label: ar ? 'عرض جدول الامتحانات' : 'View Exam Schedule',
        icon: Icons.event_note_rounded,
        onOpen: () => OfficialExamScheduleModal.show(
          context,
          profileState ?? const AcademicProfileState(),
          isArabic: ar,
        ),
      );
    }

    if (route == '/warnings' || notif.type == NotificationType.warning) {
      return _NotificationTarget(
        label: ar ? 'فتح خطة الإنقاذ الأكاديمي' : 'Open Rescue Plan',
        icon: Icons.shield_outlined,
        onOpen: () => DropRiskRescueModal.show(
          context,
          profileState: profileState,
        ),
      );
    }

    if (route == '/announcements' ||
        combined.contains('إعلان') ||
        combined.contains('تعميم') ||
        combined.contains('announcement')) {
      return _NotificationTarget(
        label: ar ? 'فتح لوحة الإعلانات' : 'Open Announcements Board',
        icon: Icons.campaign_outlined,
        onOpen: () {
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (sheetCtx) => Container(
              height: MediaQuery.of(sheetCtx).size.height * 0.8,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppDimensions.radiusModal),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: const SingleChildScrollView(
                child: AnnouncementsBoard(role: 'Student', compact: false),
              ),
            ),
          );
        },
      );
    }

    if (route == '/profile' || notif.type == NotificationType.grade) {
      return _NotificationTarget(
        label: ar ? 'فتح الملف الأكاديمي' : 'Open Academic Profile',
        icon: Icons.person_outline_rounded,
        onOpen: () {
          try {
            GoRouter.of(context).go('/profile');
          } catch (_) {}
        },
      );
    }

    return null;
  }

  String _formatExactDate(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d • $hh:$mm';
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

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openNotification(notif, ar),
                            child: Container(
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
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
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

class _NotificationTarget {
  final String label;
  final IconData icon;
  final VoidCallback onOpen;

  const _NotificationTarget({
    required this.label,
    required this.icon,
    required this.onOpen,
  });
}
