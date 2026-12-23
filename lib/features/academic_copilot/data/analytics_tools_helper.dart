import '../../../core/admin/admin_overrides_service.dart';
import '../../onboarding/data/academix_courses_catalog.dart';
import '../../onboarding/data/models/academic_course.dart';
import '../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../timetable/data/official_exam_schedule.dart';

/// Shared real-data lookup helpers for the 8 analytics tools.
class AnalyticsToolsHelper {
  AnalyticsToolsHelper._();

  static AcademicCourse resolveCourse(String code) {
    return AcademixCoursesCatalog.allCourses.firstWhere(
      (c) => c.code == code,
      orElse: () => AcademicCourse(
        code: code,
        nameEn: code,
        nameAr: code,
        credits: 3,
        category: 'Major',
      ),
    );
  }

  /// True when the student has at least one approved or pending course.
  static bool hasRegisteredCourses(AcademicProfileState profile) =>
      profile.approvedTermCourseCodes.isNotEmpty ||
      profile.pendingTermCourseCodes.isNotEmpty;

  /// Returns student's active courses (approved first, then pending).
  /// Falls back to a catalog slice for preview if the student has none yet.
  static List<AcademicCourse> studentCourses(AcademicProfileState profile) {
    final codes = <String>{
      ...profile.approvedTermCourseCodes,
      ...profile.pendingTermCourseCodes,
    };
    if (codes.isEmpty) {
      return AcademixCoursesCatalog.allCourses.take(8).toList();
    }
    return codes.map(resolveCourse).toList()
      ..sort((a, b) => a.code.compareTo(b.code));
  }

  /// Finds the upcoming exam for [courseCode] in [AdminOverridesService.effectiveExams],
  /// or null if no exam date is published.
  static OfficialExam? upcomingExamForCourse(
    String courseCode, {
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final course = resolveCourse(courseCode);
    final normEn =
        course.nameEn.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final matches = AdminOverridesService.effectiveExams
        .where((e) => e.normalizedName == normEn)
        .where((e) => !clock.isAfter(e.date.add(const Duration(days: 1))))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return matches.firstOrNull;
  }

  /// Days remaining until [exam], or null if [exam] is null.
  static int? daysUntilExam(OfficialExam? exam, {DateTime? now}) {
    if (exam == null) return null;
    final clock = now ?? DateTime.now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final target = DateTime(exam.date.year, exam.date.month, exam.date.day);
    return target.difference(today).inDays;
  }

  /// Computes the full transitive prerequisite chain for [targetCode] in BFS order.
  static List<String> transitivePrerequisites(String targetCode) {
    final visited = <String>{};
    final result = <String>[];
    final queue = <String>[targetCode];

    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      final course = AcademixCoursesCatalog.allCourses
          .where((c) => c.code == current)
          .firstOrNull;
      if (course == null) continue;
      for (final prereq in course.prerequisites) {
        if (visited.add(prereq)) {
          result.add(prereq);
          queue.add(prereq);
        }
      }
    }
    return result;
  }
}
