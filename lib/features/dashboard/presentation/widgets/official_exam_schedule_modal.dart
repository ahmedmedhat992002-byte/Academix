import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/admin/admin_overrides_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../onboarding/data/eelu_courses_catalog.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../../timetable/data/official_exam_schedule.dart';

/// Shows the official EELU BA final exam schedule (Fall 2026/2027),
/// highlighting exams that match the student's registered courses.
class OfficialExamScheduleModal extends StatefulWidget {
  final AcademicProfileState profileState;
  final bool isArabic;

  const OfficialExamScheduleModal({
    super.key,
    required this.profileState,
    required this.isArabic,
  });

  static void show(
    BuildContext context,
    AcademicProfileState profileState, {
    required bool isArabic,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OfficialExamScheduleModal(
        profileState: profileState,
        isArabic: isArabic,
      ),
    );
  }

  @override
  State<OfficialExamScheduleModal> createState() =>
      _OfficialExamScheduleModalState();
}

class _OfficialExamScheduleModalState extends State<OfficialExamScheduleModal> {
  bool _mineOnly = false;

  Set<String> get _myExamNames {
    final names = <String>[];
    for (final code in widget.profileState.currentTermCourseCodes) {
      final course = EeluCoursesCatalog.courseByCode(code);
      if (course != null) names.add(course.nameEn);
    }
    final wanted = names.map((n) => n.trim().toLowerCase()).toSet();
    return AdminOverridesService.effectiveExams
        .where((e) => wanted.contains(e.normalizedName))
        .map((e) => '${e.date}|${e.session}|${e.courseName}')
        .toSet();
  }

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isArabic;
    final mine = _myExamNames;
    final exams = AdminOverridesService.effectiveExams
        .where(
          (e) =>
              !_mineOnly ||
              mine.contains('${e.date}|${e.session}|${e.courseName}'),
        )
        .toList();

    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ar
                  ? 'جدول الامتحانات الرسمي — ${OfficialExamSchedule.termLabelAr}'
                  : 'Official exam schedule — ${OfficialExamSchedule.termLabelEn}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              ar
                  ? 'الفترة الأولى 9–11 صباحًا، والفترة الثالثة 2–4 عصرًا. مكان اللجنة يظهر لكل طالب من خدمة الاستعلام عن لجنة الامتحانات.'
                  : 'Session 1: 09:00–11:00, session 3: 14:00–16:00. Your committee/venue is in the individual exam-committee lookup.',
              style: const TextStyle(color: AppColors.primaryDark),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: Text(ar ? 'امتحاناتي المسجلة' : 'My registered exams'),
                  selected: _mineOnly,
                  onSelected: (v) => setState(() => _mineOnly = v),
                ),
                ActionChip(
                  label: Text(ar ? 'المصدر الرسمي PDF' : 'Official PDF'),
                  onPressed: () => _open(OfficialExamSchedule.sourceUrl),
                ),
                ActionChip(
                  label: Text(ar ? 'الاستعلام عن اللجنة' : 'Committee lookup'),
                  onPressed: () =>
                      _open(OfficialExamSchedule.committeeLookupUrl),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: exams.isEmpty
                  ? Center(
                      child: Text(
                        ar
                            ? 'لا توجد امتحانات مطابقة لمقرراتك المسجلة في الجدول الرسمي.'
                            : 'No exams match your registered courses in the official schedule.',
                      ),
                    )
                  : ListView.builder(
                      itemCount: exams.length,
                      itemBuilder: (context, i) {
                        final e = exams[i];
                        final isMine = mine.contains(
                          '${e.date}|${e.session}|${e.courseName}',
                        );
                        final d = e.date;
                        final dateLabel =
                            '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                        return Card(
                          color: isMine ? AppColors.cyanLight : null,
                          child: ListTile(
                            leading: Icon(
                              isMine ? Icons.star : Icons.event_note_outlined,
                              color: isMine ? AppColors.primaryRoyalBlue : null,
                            ),
                            title: Text(e.courseName),
                            subtitle: Text(
                              '$dateLabel • ${ar ? 'الفترة' : 'Session'} ${e.session} • ${e.timeRange}',
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
