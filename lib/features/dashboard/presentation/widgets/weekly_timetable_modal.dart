import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/models/timetable_slot.dart';
import '../../../../core/timetable/timetable_conflicts.dart';
import '../../../../core/services/timetable_pdf_service.dart';
import '../../../../core/services/university_database_service.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class WeeklyTimetableModal extends StatefulWidget {
  final AcademicProfileState profileState;
  const WeeklyTimetableModal({super.key, required this.profileState});

  static void show(BuildContext context, AcademicProfileState profileState) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WeeklyTimetableModal(profileState: profileState),
    );
  }

  @override
  State<WeeklyTimetableModal> createState() => _WeeklyTimetableModalState();
}

class _WeeklyTimetableModalState extends State<WeeklyTimetableModal>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<TimetableSlot> _officialSlots = [];
  Map<String, dynamic>? _publishInfo;
  bool _isLoading = true;
  bool _showAllCatalog = false;

  static const List<String> daysAr = [
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
  ];

  static const List<String> daysEn = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
  ];

  @override
  void initState() {
    super.initState();
    final nowWeekday = DateTime.now().weekday; // 1 = Mon, ..., 7 = Sun
    int initialDayIndex = 0;
    if (nowWeekday == DateTime.sunday) {
      initialDayIndex = 0;
    } else if (nowWeekday == DateTime.monday) {
      initialDayIndex = 1;
    } else if (nowWeekday == DateTime.tuesday) {
      initialDayIndex = 2;
    } else if (nowWeekday == DateTime.wednesday) {
      initialDayIndex = 3;
    } else if (nowWeekday == DateTime.thursday) {
      initialDayIndex = 4;
    }

    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: initialDayIndex,
    );

    _loadOfficialSchedule();
    UniversityDatabaseService.timetableUpdateNotifier.addListener(
      _onTimetableUpdated,
    );
  }

  @override
  void dispose() {
    UniversityDatabaseService.timetableUpdateNotifier.removeListener(
      _onTimetableUpdated,
    );
    _tabController.dispose();
    super.dispose();
  }

  void _onTimetableUpdated() {
    if (mounted) _loadOfficialSchedule();
  }

  Future<void> _loadOfficialSchedule() async {
    try {
      final slots = await UniversityDatabaseService.instance
          .getSemesterTimetable();
      final meta = await UniversityDatabaseService.instance
          .getLastTimetablePublishInfo();
      if (mounted) {
        setState(() {
          _officialSlots = slots;
          _publishInfo = meta;
          _isLoading = false;
        });
      }
    } catch (error, stack) {
      AppLogger.error('weeklyTimetable.load', error, stack);
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Published slots for the student's registered courses only.
  /// Courses without a published slot are reported as missing in the UI;
  /// no lecture/lab time, hall, link or instructor is invented here.
  List<TimetableSlot> _getStudentSchedule(List<String> enrolledCourses) {
    if (enrolledCourses.isEmpty) return [];
    if (_showAllCatalog && _officialSlots.isNotEmpty) {
      return _officialSlots;
    }
    return TimetableConflicts.forRegisteredCourses(
      enrolledCourses,
      _officialSlots,
    );
  }

  void _openMeetingLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final enrolled = widget.profileState.approvedTermCourseCodes.toList();

    if (enrolled.isEmpty) {
      return Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusModal),
          ),
        ),
        padding: const EdgeInsets.all(24),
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
            const SizedBox(height: 16),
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
                        Icons.calendar_month_rounded,
                        color: AppColors.primaryRoyalBlue,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      ar ? 'الجدول الدراسي الأسبوعي' : 'Weekly Timetable',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSecondary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_busy_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              ar
                  ? 'لم يتم تسجيل أي مقررات دراسية بعد'
                  : 'No Enrolled Courses for Timetable',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ar
                  ? 'لم يتم استيراد أو تسجيل مقررات دراسية لهذا الفصل بعد. يرجى تسجيل مواد الفصل من شاشة المقررات ليتم إظهار الجدول.'
                  : 'Official lecture and lab timetables have not been imported or registered for this term yet. Enrolled term courses will appear here automatically.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
            const Spacer(),
          ],
        ),
      );
    }

    final schedule = _getStudentSchedule(enrolled);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusModal),
        ),
      ),
      child: Column(
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppDimensions.radiusModal),
              ),
            ),
            child: Column(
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
                            Icons.calendar_month_rounded,
                            color: AppColors.primaryRoyalBlue,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ar
                                  ? 'الجدول الدراسي الأسبوعي الفصلي'
                                  : 'Weekly Semester Timetable',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textMain,
                              ),
                            ),
                            Text(
                              ar
                                  ? 'مواعيد المحاضرات والسكاشن وقاعات الحضور ورابط Zoom'
                                  : 'Lecture & Lab timings, campus halls & Zoom meeting links',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.picture_as_pdf_rounded,
                            color: AppColors.primaryRoyalBlue,
                          ),
                          tooltip: ar
                              ? 'تصدير وطباعة الجدول PDF'
                              : 'Export Timetable PDF',
                          onPressed: () async {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ar
                                      ? 'جاري تجهيز وطباعة الجدول الدراسي الرسمي...'
                                      : 'Generating official timetable PDF...',
                                ),
                              ),
                            );
                            await TimetablePdfService.instance
                                .printOrExportTimetable(
                                  profileState: widget.profileState,
                                  slots: schedule,
                                  isArabic: ar,
                                  semester:
                                      _publishInfo?['semester'] ??
                                      'خريف 2026 (Fall 2026)',
                                );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Live Publishing Sync Banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 14,
                        color: Color(0xFF166534),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _publishInfo != null
                              ? (ar
                                    ? 'جدول معتمد محدث تلقائياً بواسطة ${_publishInfo!['publishedBy'] ?? 'الكلية'} (${_publishInfo!['semester'] ?? ''})'
                                    : 'Officially published & synced by ${_publishInfo!['publishedBy'] ?? 'Administration'}')
                              : (ar
                                    ? 'لم يُنشر جدول بعد؛ تظهر المواعيد هنا بعد نشر الإدارة لها'
                                    : 'No timetable published yet; slots appear here after Admin publishes them'),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF166534),
                          ),
                        ),
                      ),
                      // View Full Catalog Toggle
                      InkWell(
                        onTap: () =>
                            setState(() => _showAllCatalog = !_showAllCatalog),
                        child: Text(
                          _showAllCatalog
                              ? (ar ? 'موادي فقط' : 'My Courses')
                              : (ar
                                    ? 'عرض جدول الكلية العام'
                                    : 'Full College Schedule'),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryRoyalBlue,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_showAllCatalog &&
                    TimetableConflicts.missingCourses(
                      enrolled,
                      _officialSlots,
                    ).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      ar
                          ? 'لا توجد مواعيد منشورة بعد لهذه المقررات المسجلة: ${TimetableConflicts.missingCourses(enrolled, _officialSlots).join('، ')}'
                          : 'No published timetable slots yet for these registered courses: ${TimetableConflicts.missingCourses(enrolled, _officialSlots).join(', ')}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
                if (TimetableConflicts.find(schedule).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      ar
                          ? '⚠️ يوجد ${TimetableConflicts.find(schedule).length} تعارض مواعيد في مقرراتك: ${TimetableConflicts.find(schedule).first.describe(arabic: true)}'
                          : '⚠️ ${TimetableConflicts.find(schedule).length} timetable conflict(s) in your courses: ${TimetableConflicts.find(schedule).first.describe(arabic: false)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.destructiveRed,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Days TabBar
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.textMuted,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: AppColors.primaryRoyalBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    tabs: [
                      for (int d = 0; d < 5; d++)
                        Tab(text: ar ? daysAr[d] : daysEn[d]),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Days TabBarView
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryRoyalBlue,
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      for (int d = 0; d < 5; d++)
                        _buildDayScheduleView(
                          dayIndex: d,
                          schedule: schedule,
                          ar: ar,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayScheduleView({
    required int dayIndex,
    required List<TimetableSlot> schedule,
    required bool ar,
  }) {
    final daySlots = schedule.where((s) => s.dayIndex == dayIndex).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    if (daySlots.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: Color(0xFFF0FDF4),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: AppColors.emeraldGreen,
                  size: 36,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                ar ? 'لا توجد محاضرات في هذا اليوم 🌴' : 'No Lectures Today 🌴',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textMain,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                ar
                    ? 'يوم مخصص للمذاكرة الذاتية، التكليفات العملية، ومشاريع الفرق.'
                    : 'Dedicated day for self-study, lab assignments & team capstone projects.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: daySlots.length,
      itemBuilder: (ctx, idx) {
        final slot = daySlots[idx];
        final course = AcademixCoursesCatalog.allCourses.firstWhere(
          (c) => c.code == slot.courseCode,
          orElse: () => AcademicCourse(
            code: slot.courseCode,
            nameEn: slot.courseCode,
            nameAr: slot.courseCode,
            credits: 3,
            category: 'College',
          ),
        );

        return Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: slot.isOnline
                  ? const Color(0xFF93C5FD)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: slot.isOnline
                            ? const Color(0xFFEFF6FF)
                            : slot.isLab
                            ? const Color(0xFFF3E8FF)
                            : const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        slot.isOnline
                            ? (ar ? 'محاضرة أونلاين 🌐' : 'Online Zoom 🌐')
                            : slot.isLab
                            ? (ar ? 'سكشن عملي 💻' : 'Lab Section 💻')
                            : (ar ? 'محاضرة في الحرم 🏛️' : 'Campus Hall 🏛️'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: slot.isOnline
                              ? AppColors.primaryRoyalBlue
                              : slot.isLab
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFF166534),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${slot.startTime} - ${slot.endTime}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMain,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${course.code} • ${course.localizedName(ar)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primaryNavyDeep,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  slot.instructor,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBackground,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        slot.isOnline
                            ? Icons.video_call_rounded
                            : Icons.location_on_outlined,
                        size: 16,
                        color: slot.isOnline
                            ? AppColors.primaryRoyalBlue
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          slot.hallOrLink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: slot.isOnline
                                ? AppColors.primaryRoyalBlue
                                : AppColors.textMain,
                            decoration: slot.isOnline
                                ? TextDecoration.underline
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                      if (slot.isOnline)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryRoyalBlue,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => _openMeetingLink(slot.hallOrLink),
                          icon: const Icon(
                            Icons.open_in_new_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                          label: Text(
                            ar ? 'انضمام' : 'Join',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
