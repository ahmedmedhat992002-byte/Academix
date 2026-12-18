import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_database_service.dart';

class AcademicMilestone {
  final String titleAr;
  final String titleEn;
  final DateTime targetDate;
  final IconData icon;
  final Color color;
  final String categoryAr;
  final String categoryEn;

  const AcademicMilestone({
    required this.titleAr,
    required this.titleEn,
    required this.targetDate,
    required this.icon,
    required this.color,
    required this.categoryAr,
    required this.categoryEn,
  });

  int get remainingDays {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final diff = target.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }
}

class AcademicCalendarWidget extends StatefulWidget {
  final bool isArabic;
  final void Function(int index)? onMilestoneTap;

  const AcademicCalendarWidget({
    super.key,
    required this.isArabic,
    this.onMilestoneTap,
  });

  @override
  State<AcademicCalendarWidget> createState() => _AcademicCalendarWidgetState();
}

class _AcademicCalendarWidgetState extends State<AcademicCalendarWidget> {
  Map<String, DateTime> _dates = UniversityDatabaseService.defaultCalendarDates();

  @override
  void initState() {
    super.initState();
    _loadDates();
    UniversityDatabaseService.calendarUpdateNotifier.addListener(_loadDates);
  }

  @override
  void dispose() {
    UniversityDatabaseService.calendarUpdateNotifier.removeListener(_loadDates);
    super.dispose();
  }

  Future<void> _loadDates() async {
    final loaded = await UniversityDatabaseService.instance.getAcademicCalendarDates();
    if (mounted) {
      setState(() => _dates = loaded);
    }
  }

  List<AcademicMilestone> get _milestones {
    final defaults = UniversityDatabaseService.defaultCalendarDates();
    return [
      AcademicMilestone(
        titleAr: 'انتهاء فترة الحذف والإضافة (Drop & Add)',
        titleEn: 'Drop & Add Period Deadline',
        targetDate: _dates['dropAdd'] ?? defaults['dropAdd']!,
        icon: Icons.edit_calendar_rounded,
        color: const Color(0xFF2563EB),
        categoryAr: 'التسجيل الأكاديمي',
        categoryEn: 'Registration',
      ),
      AcademicMilestone(
        titleAr: 'بدء امتحانات منتصف الفصل (الميدتيرم)',
        titleEn: 'Midterm Examination Period',
        targetDate: _dates['midterms'] ?? defaults['midterms']!,
        icon: Icons.timer_outlined,
        color: const Color(0xFFD97706),
        categoryAr: 'الامتحانات',
        categoryEn: 'Exams',
      ),
      AcademicMilestone(
        titleAr: 'آخر موعد للانسحاب بعذر من مقرر',
        titleEn: 'Course Withdrawal With Excuse',
        targetDate: _dates['withdrawal'] ?? defaults['withdrawal']!,
        icon: Icons.assignment_return_outlined,
        color: const Color(0xFFDC2626),
        categoryAr: 'شؤون الطلاب',
        categoryEn: 'Student Affairs',
      ),
      AcademicMilestone(
        titleAr: 'بدء الامتحانات النهائية وتسليم المشروعات',
        titleEn: 'Final Exams & Capstone Delivery',
        targetDate: _dates['finals'] ?? defaults['finals']!,
        icon: Icons.workspace_premium_outlined,
        color: const Color(0xFF7C3AED),
        categoryAr: 'نهاية الفصل',
        categoryEn: 'Semester End',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final milestones = _milestones;
    final isArabic = widget.isArabic;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: AppColors.primaryRoyalBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                    isArabic
                        ? 'التقويم الأكاديمي والعد التنازلي'
                        : 'Academic Calendar & Deadlines',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                    ),
                  ),
                ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isArabic ? 'الفصل الدراسي الأول' : 'Semester 1',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryNavyDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Scrollable Milestone Cards
          SizedBox(
            height: 112,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: milestones.length,
              itemBuilder: (ctx, i) {
                final m = milestones[i];
                final days = m.remainingDays;
                final isUrgent = days <= 5;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => widget.onMilestoneTap?.call(i),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 220,
                      margin: EdgeInsets.only(
                        right: isArabic ? 0 : 10,
                        left: isArabic ? 10 : 0,
                      ),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isUrgent
                              ? const Color(0xFFFCA5A5)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Icon(m.icon, color: m.color, size: 20),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isUrgent
                                      ? const Color(0xFFFEE2E2)
                                      : m.color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  days == 0
                                      ? (isArabic ? 'اليوم!' : 'Today!')
                                      : (isArabic
                                          ? 'متبقي $days يوم'
                                          : '$days days left'),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: isUrgent
                                        ? AppColors.destructiveRed
                                        : m.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isArabic ? m.titleAr : m.titleEn,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                              height: 1.3,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${m.targetDate.day}/${m.targetDate.month}/${m.targetDate.year} • ${isArabic ? m.categoryAr : m.categoryEn}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(
                                Icons.touch_app_outlined,
                                size: 14,
                                color: AppColors.primaryRoyalBlue,
                              ),
                            ],
                          ),
                        ],
                      ),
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
