import '../onboarding/data/eelu_courses_catalog.dart';
import '../onboarding/data/models/academic_course.dart';
import '../onboarding/presentation/cubit/academic_profile_cubit.dart';

class DegreePlan {
  DegreePlan(this.profile) {
    if (EeluCoursesCatalog.isNewRegulationMajor(profile.majorDepartment)) {
      for (final course in EeluCoursesCatalog.planCourses(
        major: profile.majorDepartment,
        minor: profile.minorDepartment,
        includeAllManagementMinors: true,
      )) {
        courses[course.code] = course;
      }
      return;
    }
    for (final course in EeluCoursesCatalog.allCourses) {
      final old = courses[course.code];
      if (old == null || priority(course) > priority(old)) {
        courses[course.code] = course;
      }
    }
  }
  final AcademicProfileState profile;
  final courses = <String, AcademicCourse>{};

  /// Category targets. Accounting/Management use the new-regulation
  /// Detailed Study Plan and sum to exactly 130 credits:
  /// general (HU) 14 + shared faculty 53 + major 63 (Accounting), or
  /// general 14 + shared faculty 53 + major/project 48 + minor 15
  /// (Management). Ahmed confirmed every major graduates at 130 credits.
  /// For majors whose new-regulation course plan is not in the supplied
  /// PDF, no courses are invented: the legacy category targets are
  /// reduced by 14 credits in elective/free categories only
  /// (general electives 10→4, faculty electives 6→3, major electives
  /// 12→9, free electives 6→4), preserving all core targets until the
  /// official plan for each major is supplied.
  List<int> get targets => switch (profile.majorDepartment) {
    'Accounting' => const [14, 0, 53, 0, 63, 0, 0, 0, 0],
    'Management' => const [14, 0, 53, 0, 48, 0, 15, 0, 0],
    _ => const [15, 4, 56, 3, 24, 9, 9, 6, 4],
  };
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
    if (EeluCoursesCatalog.isNewRegulationMajor(profile.majorDepartment)) {
      final sharedCodes = EeluCoursesCatalog.sharedSemesterCodes
          .expand((term) => term)
          .toSet();
      if (sharedCodes.contains(c.code)) {
        return c.code.startsWith('HU') ? 0 : 2;
      }
      if (profile.majorDepartment == 'Management') {
        final minorCodes = EeluCoursesCatalog
            .managementMinorSemesterCodes
            .values
            .expand((terms) => terms)
            .expand((term) => term)
            .toSet();
        if (minorCodes.contains(c.code)) return 6;
      }
      return 4;
    }
    const shared = {
      'BIS': {'ECM301', 'MKT402', 'ACC304'},
      'Finance': {'ECM301', 'MGT405'},
      'Marketing': {'MKT307', 'MKT301', 'MKT402', 'MGT404'},
      'Accounting': {'MGT405'},
    };
    if (c.code == 'PRJ401' || c.code == 'PRJ402') return null;
    if (minorCore[profile.minorDepartment]?.contains(c.code) == true &&
        c.department != profile.majorDepartment) {
      return 6;
    }
    if ((shared[profile.majorDepartment]?.contains(c.code) ?? false) &&
        c.department != profile.majorDepartment) {
      return 5;
    }
    if (c.category == 'General') return c.isMandatory ? 0 : 1;
    if (c.category == 'College') return c.isMandatory ? 2 : 3;
    if (c.department == profile.majorDepartment) return c.isMandatory ? 4 : 5;
    if (c.department == profile.minorDepartment) {
      return (minorCore[c.department]?.contains(c.code) ?? false) ? 6 : 7;
    }
    return 8;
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
