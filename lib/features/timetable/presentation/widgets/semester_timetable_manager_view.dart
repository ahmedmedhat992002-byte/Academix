import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/import/csv_import.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/models/timetable_slot.dart';
import '../../../../core/timetable/timetable_conflicts.dart';
import '../../../../shared/widgets/csv_import_dialog.dart';
import '../../../../core/services/university_database_service.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../../core/utils/friendly_error.dart';

class SemesterTimetableManagerView extends StatefulWidget {
  final bool isAdvisor;

  const SemesterTimetableManagerView({super.key, required this.isAdvisor});

  @override
  State<SemesterTimetableManagerView> createState() =>
      _SemesterTimetableManagerViewState();
}

class _SemesterTimetableManagerViewState
    extends State<SemesterTimetableManagerView> {
  bool _isLoading = true;
  List<TimetableSlot> _slots = [];
  Map<String, dynamic>? _publishInfo;

  String _selectedSemester = 'خريف 2026 (Fall 2026)';
  final List<String> _semesters = [
    'خريف 2026 (Fall 2026)',
    'ربيع 2027 (Spring 2027)',
    'صيف 2026 (Summer 2026)',
  ];

  int _dayFilter = -1; // -1: All, 0: Sun, 1: Mon, 2: Tue, 3: Wed, 4: Thu
  String _typeFilter = 'All'; // 'All', 'Lecture', 'Lab'
  String _searchQuery = '';

  static const List<String> _daysAr = [
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
  ];

  static const List<String> _daysEn = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    UniversityDatabaseService.timetableUpdateNotifier.addListener(
      _onRemoteUpdate,
    );
  }

  @override
  void dispose() {
    UniversityDatabaseService.timetableUpdateNotifier.removeListener(
      _onRemoteUpdate,
    );
    super.dispose();
  }

  void _onRemoteUpdate() {
    if (mounted) _loadData(showSpinner: false);
  }

  Future<void> _loadData({bool showSpinner = true}) async {
    if (showSpinner) setState(() => _isLoading = true);
    try {
      final slots = await UniversityDatabaseService.instance
          .getSemesterTimetable(semester: _selectedSemester);
      final meta = await UniversityDatabaseService.instance
          .getLastTimetablePublishInfo();
      if (mounted) {
        setState(() {
          _slots = slots;
          _publishInfo = meta;
          _isLoading = false;
        });
      }
    } catch (error, stack) {
      AppLogger.error('timetable.load', error, stack);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  List<TimetableSlot> get _filteredSlots {
    return _slots.where((s) {
      if (_dayFilter != -1 && s.dayIndex != _dayFilter) return false;
      if (_typeFilter == 'Lecture' && s.isLab) return false;
      if (_typeFilter == 'Lab' && !s.isLab) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase().trim();
        final matchesCode = s.courseCode.toLowerCase().contains(q);
        final matchesInstructor = s.instructor.toLowerCase().contains(q);
        final matchesHall = s.hallOrLink.toLowerCase().contains(q);
        if (!matchesCode && !matchesInstructor && !matchesHall) return false;
      }
      return true;
    }).toList()..sort((a, b) {
      if (a.dayIndex != b.dayIndex) return a.dayIndex.compareTo(b.dayIndex);
      return a.startTime.compareTo(b.startTime);
    });
  }

  void _showAddEditSlotModal({TimetableSlot? slotToEdit}) {
    final ar = AppStrings.of(context).isArabic;
    final isEditing = slotToEdit != null;

    AcademicCourse selectedCourse = AcademixCoursesCatalog.allCourses.firstWhere(
      (c) => c.code == (slotToEdit?.courseCode ?? 'CS101'),
      orElse: () => AcademixCoursesCatalog.allCourses.first,
    );

    int selectedDay = slotToEdit?.dayIndex ?? 0;
    bool isLab = slotToEdit?.isLab ?? false;
    bool isOnline = slotToEdit?.isOnline ?? false;

    final startCtrl = TextEditingController(
      text: slotToEdit?.startTime ?? '09:00',
    );
    final endCtrl = TextEditingController(text: slotToEdit?.endTime ?? '11:00');
    final hallCtrl = TextEditingController(
      text:
          slotToEdit?.hallOrLink ??
          (isOnline
              ? 'https://zoom.us/j/academix_class'
              : 'مدرج 101 - مبنى الفراعنة'),
    );
    final instructorCtrl = TextEditingController(
      text:
          slotToEdit?.instructor ??
          (isLab ? 'م. معيد السكشن' : 'أ.د. أستاذ المقرر'),
    );
    final sectionCtrl = TextEditingController(
      text: slotToEdit?.section ?? 'الشعبة 1',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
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
                          child: Icon(
                            isEditing
                                ? Icons.edit_calendar_rounded
                                : Icons.add_alarm_rounded,
                            color: AppColors.primaryRoyalBlue,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isEditing
                              ? (ar
                                    ? 'تعديل موعد بالمحاضرة/السكشن'
                                    : 'Edit Timetable Slot')
                              : (ar
                                    ? 'إضافة موعد محاضرة أو سكشن'
                                    : 'Add Timetable Slot'),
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
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. Choose Course
                Text(
                  ar ? 'المقرر الدراسي:' : 'Select Course:',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBackground,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: selectedCourse.code,
                      items: AcademixCoursesCatalog.allCourses.map((c) {
                        return DropdownMenuItem(
                          value: c.code,
                          child: Text(
                            '${c.code} - ${ar ? c.nameAr : c.nameEn}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (code) {
                        if (code == null) return;
                        setMState(() {
                          selectedCourse = AcademixCoursesCatalog.allCourses
                              .firstWhere((c) => c.code == code);
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Day & Session Type
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ar ? 'يوم الأسبوع:' : 'Day of Week:',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.scaffoldBackground,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                isExpanded: true,
                                value: selectedDay,
                                items: List.generate(5, (d) {
                                  return DropdownMenuItem(
                                    value: d,
                                    child: Text(
                                      ar ? _daysAr[d] : _daysEn[d],
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  );
                                }),
                                onChanged: (d) =>
                                    setMState(() => selectedDay = d ?? 0),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ar ? 'نوع الجلسة:' : 'Session Type:',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => setMState(() => isLab = false),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: !isLab
                                          ? AppColors.primaryRoyalBlue
                                          : AppColors.surfaceSecondary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      ar ? 'محاضرة' : 'Lecture',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: !isLab
                                            ? Colors.white
                                            : AppColors.textMain,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: InkWell(
                                  onTap: () => setMState(() => isLab = true),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isLab
                                          ? const Color(0xFF7C3AED)
                                          : AppColors.surfaceSecondary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      ar ? 'سكشن' : 'Lab',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isLab
                                            ? Colors.white
                                            : AppColors.textMain,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. Time range
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ar ? 'وقت البدء (س:د):' : 'Start Time:',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: startCtrl,
                            decoration: InputDecoration(
                              hintText: '09:00',
                              filled: true,
                              fillColor: AppColors.scaffoldBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ar ? 'وقت الانتهاء (س:د):' : 'End Time:',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: endCtrl,
                            decoration: InputDecoration(
                              hintText: '11:00',
                              filled: true,
                              fillColor: AppColors.scaffoldBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 4. Delivery Mode (Campus vs Online)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ar
                          ? 'طريقة الحضور (أونلاين Zoom):'
                          : 'Online Zoom Lecture:',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Switch(
                      value: isOnline,
                      activeThumbColor: AppColors.primaryRoyalBlue,
                      onChanged: (val) {
                        setMState(() {
                          isOnline = val;
                          if (val && !hallCtrl.text.startsWith('http')) {
                            hallCtrl.text =
                                'https://zoom.us/j/academix_${selectedCourse.code.toLowerCase()}';
                          } else if (!val && hallCtrl.text.startsWith('http')) {
                            hallCtrl.text = 'مدرج 101 - مبنى الفراعنة';
                          }
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // 5. Hall or Zoom Link
                Text(
                  isOnline
                      ? (ar
                            ? 'رابط المحاضرة الإلكترونية:'
                            : 'Meeting Link URL:')
                      : (ar ? 'مكان القاعة / المدرج:' : 'Campus Hall / Room:'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: hallCtrl,
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      isOnline
                          ? Icons.video_call_rounded
                          : Icons.location_on_rounded,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: AppColors.scaffoldBackground,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 6. Instructor & Section
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ar ? 'أستاذ / معيد المقرر:' : 'Instructor Name:',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: instructorCtrl,
                            decoration: InputDecoration(
                              hintText: isLab
                                  ? 'م. معيد السكشن'
                                  : 'أ.د. أستاذ المادة',
                              filled: true,
                              fillColor: AppColors.scaffoldBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ar ? 'الشعبة:' : 'Section:',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: sectionCtrl,
                            decoration: InputDecoration(
                              hintText: 'الشعبة 1',
                              filled: true,
                              fillColor: AppColors.scaffoldBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Submit Button
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryRoyalBlue,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final newSlot = TimetableSlot(
                      id:
                          slotToEdit?.id ??
                          '${selectedCourse.code}_${selectedDay}_${startCtrl.text}_${isLab ? 'lab' : 'lec'}',
                      courseCode: selectedCourse.code,
                      dayNameAr: _daysAr[selectedDay],
                      dayNameEn: _daysEn[selectedDay],
                      dayIndex: selectedDay,
                      startTime: startCtrl.text.trim(),
                      endTime: endCtrl.text.trim(),
                      isOnline: isOnline,
                      hallOrLink: hallCtrl.text.trim(),
                      instructor: instructorCtrl.text.trim(),
                      isLab: isLab,
                      semester: _selectedSemester,
                      section: sectionCtrl.text.trim(),
                    );

                    Navigator.pop(ctx);
                    final publisher = widget.isAdvisor
                        ? 'المرشد الأكاديمي'
                        : 'إدارة الكلية (Admin)';
                    await UniversityDatabaseService.instance
                        .addOrUpdateTimetableSlot(
                          newSlot,
                          publisher: publisher,
                        );
                    await _loadData(showSpinner: false);

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ar
                                ? 'تم حفظ وتحديث موعد المقرر في الجدول الدراسي بنجاح ✅'
                                : 'Timetable slot updated successfully ✅',
                          ),
                          backgroundColor: AppColors.accentTeal,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    isEditing
                        ? (ar ? 'تحديث الموعد في الجدول' : 'Update Slot')
                        : (ar ? 'إضافة الموعد للجدول' : 'Add Slot to Schedule'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _importTimetableCsv() async {
    final ar = AppStrings.of(context).isArabic;
    await showCsvImportDialog<TimetableSlot>(
      context: context,
      arabic: ar,
      title: ar ? 'استيراد الجدول CSV/Excel' : 'Import timetable CSV/Excel',
      formatHint: ar
          ? 'الأعمدة المطلوبة: course_code,day,start,end ويمكن إضافة type,online,hall_or_link,instructor,semester,section. اليوم Sunday-Thursday أو الأحد-الخميس أو 0-4، والوقت بصيغة 09:00. هتشوف معاينة والأخطاء والتعارضات قبل الحفظ.'
          : 'Required columns: course_code,day,start,end; optional type,online,hall_or_link,instructor,semester,section. Day is Sunday-Thursday, الأحد-الخميس, or 0-4; times are 09:00 style. Preview, errors and conflicts are shown before saving.',
      parse: (source) =>
          CsvImport.parseTimetable(source, defaultSemester: _selectedSemester),
      describeRow: (slot) =>
          '${slot.courseCode} • ${ar ? slot.dayNameAr : slot.dayNameEn} '
          '${slot.startTime}-${slot.endTime}'
          '${slot.isLab ? (ar ? ' • سكشن' : ' • lab') : ''}',
      onConfirm: (rows) async {
        final conflicts = TimetableConflicts.find([..._slots, ...rows]);
        if (conflicts.isNotEmpty) {
          throw FormatException(
            ar
                ? 'يوجد ${conflicts.length} تعارض مواعيد، أولها: ${conflicts.first.describe(arabic: true)}. لم يتم الحفظ.'
                : '${conflicts.length} timetable conflict(s), first: ${conflicts.first.describe(arabic: false)}. Nothing was saved.',
          );
        }
        final merged = <String, TimetableSlot>{
          for (final slot in _slots) slot.id: slot,
        };
        for (final slot in rows) {
          merged[slot.id] = slot;
        }
        final publisher = widget.isAdvisor
            ? 'المرشد الأكاديمي'
            : 'إدارة الكلية (Admin)';
        await UniversityDatabaseService.instance.saveSemesterTimetable(
          merged.values.toList(),
          publishedBy: publisher,
          semester: _selectedSemester,
          notifyStudents: true,
        );
        await _loadData(showSpinner: false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ar
                  ? 'تم استيراد ${rows.length} موعد جدول 🟢'
                  : 'Imported ${rows.length} timetable slot(s) 🟢',
            ),
            backgroundColor: AppColors.accentTeal,
          ),
        );
      },
    );
  }

  void _confirmPublish() {
    final ar = AppStrings.of(context).isArabic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.campaign_rounded, color: AppColors.emeraldGreen),
            const SizedBox(width: 8),
            Text(
              ar ? 'نشر وتعميم الجدول للطلاب' : 'Publish Timetable to Students',
            ),
          ],
        ),
        content: Text(
          ar
              ? 'هل ترغب في نشر وتعميم هذا الجدول (${_slots.length} جلسة) رسمياً لجميع الطلاب وتحديثه تلقائياً في شاشاتهم وإرسال إشعار فوري؟'
              : 'Publish this timetable (${_slots.length} sessions) officially to all students? It will update dynamically on their dashboards with a live push notification.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emeraldGreen,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final publisher = widget.isAdvisor
                  ? 'المرشد الأكاديمي'
                  : 'إدارة الكلية (Admin)';
              await UniversityDatabaseService.instance.saveSemesterTimetable(
                _slots,
                publishedBy: publisher,
                semester: _selectedSemester,
                notifyStudents: true,
              );
              await _loadData(showSpinner: false);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ar
                          ? 'تم نشر وتحديث الجدول الدراسي لجميع الطلاب بنجاح 🚀'
                          : 'Timetable officially published to all students 🚀',
                    ),
                    backgroundColor: AppColors.emeraldGreen,
                  ),
                );
              }
            },
            child: Text(
              ar ? 'نشر فوري الآن' : 'Publish Live',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCalendarDeadlinesDialog() async {
    final ar = AppStrings.of(context).isArabic;
    final current = await UniversityDatabaseService.instance
        .getAcademicCalendarDates();
    if (!mounted) return;
    final draft = Map<String, DateTime>.from(current);

    final labels = {
      'dropAdd': ar
          ? 'انتهاء الحذف والإضافة (Drop & Add)'
          : 'Drop & Add Deadline',
      'midterms': ar ? 'بدء امتحانات الميدتيرم' : 'Midterm Exams Start',
      'withdrawal': ar
          ? 'آخر موعد للانسحاب بعذر'
          : 'Course Withdrawal Deadline',
      'finals': ar ? 'بدء الامتحانات النهائية' : 'Final Exams Start',
    };

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: Text(
            ar
                ? 'تحديث تواريخ التقويم الأكاديمي'
                : 'Academic Calendar Deadlines',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: labels.entries.map((entry) {
                final dt = draft[entry.key] ?? DateTime.now();
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    entry.value,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${dt.day}/${dt.month}/${dt.year}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primaryRoyalBlue,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.edit_calendar_rounded,
                    size: 18,
                    color: AppColors.primaryRoyalBlue,
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: dt,
                      firstDate: DateTime(2025),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setDState(() => draft[entry.key] = picked);
                    }
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ar ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryRoyalBlue,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                final publisher = widget.isAdvisor
                    ? 'المرشد الأكاديمي'
                    : 'إدارة الكلية (Admin)';
                await UniversityDatabaseService.instance
                    .saveAcademicCalendarDates(
                      draft,
                      publishedBy: publisher,
                      notifyStudents: true,
                    );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ar
                            ? 'تم تحديث تواريخ التقويم الأكاديمي عند جميع الطلاب 📅'
                            : 'Academic calendar deadlines updated for all students 📅',
                      ),
                      backgroundColor: AppColors.emeraldGreen,
                    ),
                  );
                }
              },
              child: Text(
                ar ? 'حفظ ونشر' : 'Save & Publish',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteSlot(TimetableSlot slot) {
    final ar = AppStrings.of(context).isArabic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ar ? 'حذف من الجدول' : 'Delete Slot'),
        content: Text(
          ar
              ? 'هل أنت متأكد من حذف جلسة ${slot.courseCode} (${slot.dayNameAr} ${slot.startTime}) من الجدول؟'
              : 'Are you sure you want to remove ${slot.courseCode} (${slot.dayNameEn} ${slot.startTime})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructiveRed,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final publisher = widget.isAdvisor
                  ? 'المرشد الأكاديمي'
                  : 'إدارة الكلية (Admin)';
              await UniversityDatabaseService.instance.deleteTimetableSlot(
                slot.id,
                publisher: publisher,
              );
              await _loadData(showSpinner: false);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ar
                          ? 'تم حذف الجلسة من الجدول'
                          : 'Slot removed from schedule',
                    ),
                  ),
                );
              }
            },
            child: Text(
              ar ? 'حذف' : 'Delete',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final filtered = _filteredSlots;
    final totalLectures = _slots.where((s) => !s.isLab).length;
    final totalLabs = _slots.where((s) => s.isLab).length;

    return Column(
      children: [
        // 1. Top Control Bar: Semester Selector & Publishing Status
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.primaryRoyalBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ar
                              ? 'الجدول الدراسي الفصلي ومواعيد القاعات'
                              : 'Semester Timetable Management',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                        Text(
                          _publishInfo != null
                              ? (ar
                                    ? 'آخر نشر: ${_publishInfo!['publishedBy'] ?? ''}'
                                    : 'Published by: ${_publishInfo!['publishedBy'] ?? ''}')
                              : (ar
                                    ? 'جاهز للنشر والتحديث الفوري'
                                    : 'Ready to publish live'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Semester Dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedSemester,
                        items: _semesters.map((s) {
                          return DropdownMenuItem(
                            value: s,
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _selectedSemester = val);
                          _loadData();
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Action Buttons Row
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: const BorderSide(color: Color(0xFF93C5FD)),
                        backgroundColor: const Color(0xFFEFF6FF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _showAddEditSlotModal(),
                      icon: const Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: AppColors.primaryRoyalBlue,
                      ),
                      label: Text(
                        ar ? 'إضافة موعد' : 'Add Slot',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryRoyalBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: const BorderSide(color: Color(0xFFC7D2FE)),
                        backgroundColor: const Color(0xFFEEF2FF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _importTimetableCsv,
                      icon: const Icon(
                        Icons.upload_file_outlined,
                        size: 16,
                        color: Color(0xFF4F46E5),
                      ),
                      label: Text(
                        ar ? 'استيراد CSV' : 'Import CSV',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4F46E5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        backgroundColor: AppColors.emeraldGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: _confirmPublish,
                      icon: const Icon(Icons.campaign_rounded, size: 16),
                      label: Text(
                        ar ? 'نشر للطلاب' : 'Publish',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    side: const BorderSide(color: Color(0xFFFDE68A)),
                    backgroundColor: const Color(0xFFFFFBEB),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _showCalendarDeadlinesDialog,
                  icon: const Icon(
                    Icons.event_note_rounded,
                    size: 16,
                    color: Color(0xFFD97706),
                  ),
                  label: Text(
                    ar
                        ? 'تعديل تواريخ التقويم الأكاديمي للفصل (الحذف / الميدتيرم / الفاينال)'
                        : 'Edit Semester Calendar Deadlines',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Search Bar
              TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: ar
                      ? 'بحث بكود المادة، اسم الدكتور، أو القاعة...'
                      : 'Search course, instructor or hall...',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  filled: true,
                  fillColor: AppColors.scaffoldBackground,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Filter Chips: Days & Type
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      selected: _dayFilter == -1,
                      label: Text(
                        ar ? 'كل الأيام' : 'All Days',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onSelected: (_) => setState(() => _dayFilter = -1),
                    ),
                    const SizedBox(width: 6),
                    for (int d = 0; d < 5; d++) ...[
                      FilterChip(
                        selected: _dayFilter == d,
                        label: Text(
                          ar ? _daysAr[d] : _daysEn[d],
                          style: const TextStyle(fontSize: 11),
                        ),
                        onSelected: (_) => setState(() => _dayFilter = d),
                      ),
                      const SizedBox(width: 6),
                    ],
                    const SizedBox(width: 10),
                    Container(
                      height: 20,
                      width: 1,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(width: 10),
                    FilterChip(
                      selected: _typeFilter == 'All',
                      label: Text(
                        ar
                            ? 'الكل (${_slots.length})'
                            : 'All (${_slots.length})',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onSelected: (_) => setState(() => _typeFilter = 'All'),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      selected: _typeFilter == 'Lecture',
                      label: Text(
                        ar
                            ? 'محاضرات ($totalLectures)'
                            : 'Lectures ($totalLectures)',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onSelected: (_) =>
                          setState(() => _typeFilter = 'Lecture'),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      selected: _typeFilter == 'Lab',
                      label: Text(
                        ar ? 'سكاشن ($totalLabs)' : 'Labs ($totalLabs)',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onSelected: (_) => setState(() => _typeFilter = 'Lab'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (TimetableConflicts.find(_slots).isNotEmpty)
          Container(
            width: double.infinity,
            color: const Color(0xFFFEF2F2),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              ar
                  ? '⚠️ يوجد ${TimetableConflicts.find(_slots).length} تعارض مواعيد: ${TimetableConflicts.find(_slots).first.describe(arabic: true)}'
                  : '⚠️ ${TimetableConflicts.find(_slots).length} timetable conflict(s): ${TimetableConflicts.find(_slots).first.describe(arabic: false)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.destructiveRed,
              ),
            ),
          ),

        // 2. Timetable Slots List
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryRoyalBlue,
                  ),
                )
              : filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.event_busy_rounded,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ar
                            ? 'لا توجد مواعيد مطابقة لهذا الفلتر'
                            : 'No timetable slots found',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryRoyalBlue,
                        ),
                        onPressed: _importTimetableCsv,
                        icon: const Icon(Icons.upload_file_outlined, size: 16),
                        label: Text(
                          ar
                              ? 'استيراد جدول CSV/Excel'
                              : 'Import timetable CSV/Excel',
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(
                    AppDimensions.screenMarginHorizontal,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, idx) {
                    final slot = filtered[idx];
                    final course = AcademixCoursesCatalog.allCourses.firstWhere(
                      (c) => c.code == slot.courseCode,
                      orElse: () => AcademicCourse(
                        code: slot.courseCode,
                        nameEn: slot.courseCode,
                        nameAr: slot.courseCode,
                        credits: 3,
                        category: 'Major',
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
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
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
                                            ? (ar
                                                  ? 'أونلاين Zoom 🌐'
                                                  : 'Online Zoom 🌐')
                                            : slot.isLab
                                            ? (ar
                                                  ? 'سكشن معمل 💻'
                                                  : 'Lab Section 💻')
                                            : (ar
                                                  ? 'محاضرة بالحرم 🏛️'
                                                  : 'Campus Hall 🏛️'),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: slot.isOnline
                                              ? AppColors.primaryRoyalBlue
                                              : slot.isLab
                                              ? const Color(0xFF7C3AED)
                                              : const Color(0xFF166534),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceSecondary,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        ar ? slot.dayNameAr : slot.dayNameEn,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Text(
                                      '${slot.startTime} - ${slot.endTime}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.primaryRoyalBlue,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => _showAddEditSlotModal(
                                        slotToEdit: slot,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: AppColors.destructiveRed,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => _confirmDeleteSlot(slot),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${slot.courseCode} - ${course.localizedName(ar)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryNavyDeep,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  slot.isOnline
                                      ? Icons.video_call_outlined
                                      : Icons.location_on_outlined,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    slot.hallOrLink,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: slot.isOnline
                                          ? AppColors.primaryRoyalBlue
                                          : AppColors.textMuted,
                                      decoration: slot.isOnline
                                          ? TextDecoration.underline
                                          : TextDecoration.none,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Icon(
                                  Icons.person_outline,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  slot.instructor,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
