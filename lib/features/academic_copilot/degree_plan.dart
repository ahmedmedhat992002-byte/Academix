import '../onboarding/data/academix_courses_catalog.dart';
import '../onboarding/data/models/academic_course.dart';
import '../onboarding/presentation/cubit/academic_profile_cubit.dart';

class DegreePlan {
  DegreePlan(this.profile) {
    // Management is the main specialisation; Accounting/Marketing/
    // Finance/Supply Chain/MIS are sub-specialisations within it.
    for (final course in AcademixCoursesCatalog.planCourses(
      major: AcademixCoursesCatalog.mainSpecialization,
      minor: subSpecialization,
      includeAllManagementMinors: true,
    )) {
      courses[course.code] = course;
    }
    // Sub-specialisations without a PDF plan (Marketing, Supply Chain)
    // keep existing catalog courses as the minor pool; none invented.
    if (!AcademixCoursesCatalog.managementMinorSemesterCodes.containsKey(
          subSpecialization,
        ) &&
        subSpecialization != 'Accounting') {
      for (final course in AcademixCoursesCatalog.allCourses) {
        if (course.department == subSpecialization) {
          courses[course.code] = course;
        }
      }
    }
  }

  String get subSpecialization =>
      AcademixCoursesCatalog.normalizeSubSpecialization(
        profile.majorDepartment,
        profile.minorDepartment,
      );

  final AcademicProfileState profile;
  final courses = <String, AcademicCourse>{};

  /// Targets sum to 130 for every sub-specialisation within
  /// Management: Accounting uses its PDF plan (14+53+63); the others
  /// use the Management structure (14+53+48+15).
  List<int> get targets => subSpecialization == 'Accounting'
      ? const [14, 0, 53, 0, 63, 0, 0, 0, 0]
      : const [14, 0, 53, 0, 48, 0, 15, 0, 0];
  static const minorCore = {
    'BIS': {'BIS303', 'BIS304', 'BIS305', 'BIS401', 'BIS405'},
    'MIS': {'BIS303', 'BIS304', 'BIS305', 'BIS401', 'BIS405'},
    'Accounting': {'ACC302', 'ACC303', 'ACC305'},
    'Marketing': {'MKT304', 'MKT303', 'MKT306'},
    'Finance': {'FIN301', 'FIN302', 'FIN303', 'FIN304', 'FIN311'},
    'Management': {'MGT301', 'MGT302', 'MGT406'},
    'E-Commerce': {'ECM301', 'ECM302', 'ECM305', 'ECM304'},
  };
  int priority(AcademicCourse c) {
    if (c.category == 'General' || c.category == 'College') return 4;
    if (c.department == profile.majorDepartment) return 3;
    if (c.department == profile.minorDepartment) return 2;
    return 1;
  }

  Set<String> get passed => profile.passedCoursesWithGrades.entries
      .where(
        (e) => const {
          'A+',
          'A',
          'B+',
          'B',
          'C+',
          'C',
          'D+',
          'D',
        }.contains(e.value),
      )
      .map((e) => e.key)
      .toSet();

  int? group(AcademicCourse c) {
    final sharedCodes = AcademixCoursesCatalog.sharedSemesterCodes
        .expand((term) => term)
        .toSet();
    if (sharedCodes.contains(c.code)) {
      return c.code.startsWith('HU') ? 0 : 2;
    }
    if (subSpecialization == 'Accounting') return 4;
    final minorCodes =
        AcademixCoursesCatalog.managementMinorSemesterCodes[subSpecialization]
            ?.expand((term) => term)
            .toSet();
    if (minorCodes?.contains(c.code) ?? false) return 6;
    if (c.department == subSpecialization &&
        c.department != AcademixCoursesCatalog.mainSpecialization) {
      return 6;
    }
    return 4;
  }

  List<int> earned(Set<String> completed) {
    final totals = List.filled(targets.length, 0);
    int science = 0, humanities = 0;
    for (final code in completed) {
      final c = courses[code];
      if (c == null) continue;
      final i = group(c);
      if (i == null) continue;
      if (i == 1) {
        if (code.startsWith('SCI')) {
          science += c.credits;
        } else {
          humanities += c.credits;
        }
      } else {
        totals[i] = (totals[i] + c.credits).clamp(0, targets[i]);
      }
    }
    final generalElectiveCap = targets[1];
    totals[1] =
        (science.clamp(0, (generalElectiveCap / 2).ceil()) +
                humanities.clamp(0, (generalElectiveCap / 2).ceil()))
            .clamp(0, generalElectiveCap);
    return totals;
  }

  int remaining(Set<String> completed) =>
      targets.reduce((a, b) => a + b) -
      earned(completed).reduce((a, b) => a + b);
  bool available(AcademicCourse c, Set<String> completed) {
    if (completed.contains(c.code) ||
        !c.prerequisites.every(completed.contains)) {
      return false;
    }
    if (c.minEarnedCredits == 0) return true;
    final earnedCredits = completed.fold<int>(
      0,
      (sum, code) => sum + (courses[code]?.credits ?? 0),
    );
    return earnedCredits >= c.minEarnedCredits;
  }

  List<String> unlocks(Set<String> selection) {
    final before = passed, after = {...before, ...selection};
    return courses.values
        .where((c) => !available(c, before) && available(c, after))
        .map((c) => c.code)
        .toList()
      ..sort();
  }
}
