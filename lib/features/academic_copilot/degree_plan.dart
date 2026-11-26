import '../onboarding/data/eelu_courses_catalog.dart';
import '../onboarding/data/models/academic_course.dart';
import '../onboarding/presentation/cubit/academic_profile_cubit.dart';

class DegreePlan {
  DegreePlan(this.profile) {
    for (final course in EeluCoursesCatalog.allCourses) {
      final old = courses[course.code];
      if (old == null || priority(course) > priority(old)) {
        courses[course.code] = course;
      }
    }
  }
  final AcademicProfileState profile;
  final courses = <String, AcademicCourse>{};
  static const targets = [15, 10, 56, 6, 24, 12, 9, 6, 6];
  static const minorCore = {
    'BIS': {'BIS302', 'BIS303', 'BIS402'},
    'Accounting': {'ACC302', 'ACC303', 'ACC305'},
    'Marketing': {'MKT304', 'MKT303', 'MKT306'},
    'Finance': {'FIN301', 'FIN302', 'FIN401'},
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
    totals[1] = (science.clamp(0, 6) + humanities.clamp(0, 6)).clamp(0, 10);
    return totals;
  }

  int remaining(Set<String> completed) =>
      targets.reduce((a, b) => a + b) -
      earned(completed).reduce((a, b) => a + b);
  bool available(AcademicCourse c, Set<String> completed) =>
      !completed.contains(c.code) && c.prerequisites.every(completed.contains);
  List<String> unlocks(Set<String> selection) {
    final before = passed, after = {...before, ...selection};
    return courses.values
        .where((c) => !available(c, before) && available(c, after))
        .map((c) => c.code)
        .toList()
      ..sort();
  }
}
