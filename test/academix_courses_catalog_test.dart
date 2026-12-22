import 'package:acadmix_app/features/academic_copilot/degree_plan.dart';
import 'package:acadmix_app/features/onboarding/data/academix_courses_catalog.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('new-regulation Detailed Study Plan', () {
    test('Accounting totals 130 credits with PDF semester totals', () {
      expect(AcademixCoursesCatalog.planCreditHours(major: 'Accounting'), 130);
      final semesterTotals = [
        for (var year = 1; year <= 4; year++)
          for (var semester = 1; semester <= 2; semester++)
            AcademixCoursesCatalog.getCoursesForSemester(
              year: year,
              semester: semester,
              major: 'Accounting',
            ).fold<int>(0, (sum, course) => sum + course.credits),
      ];
      expect(semesterTotals, [17, 16, 18, 16, 15, 15, 16, 17]);
    });

    test('Management totals 130 credits for each PDF minor', () {
      for (final minor in ['BIS', 'MIS', 'Finance']) {
        expect(
          AcademixCoursesCatalog.planCreditHours(major: 'Management', minor: minor),
          130,
          reason: minor,
        );
      }
      final semesterTotals = [
        for (var year = 1; year <= 4; year++)
          for (var semester = 1; semester <= 2; semester++)
            AcademixCoursesCatalog.getCoursesForSemester(
              year: year,
              semester: semester,
              major: 'Management',
              minor: 'Finance',
            ).fold<int>(0, (sum, course) => sum + course.credits),
      ];
      expect(semesterTotals, [17, 16, 18, 16, 15, 15, 16, 17]);
    });

    test('Management without a PDF minor does not invent minor courses', () {
      expect(AcademixCoursesCatalog.planCreditHours(major: 'Management'), 115);
      final seventh = AcademixCoursesCatalog.getCoursesForSemester(
        year: 4,
        semester: 1,
        major: 'Management',
      );
      expect(seventh.map((course) => course.code), [
        'MGT401',
        'MGT402',
        'PC401',
      ]);
    });

    test('DegreePlan targets sum to 130 within Management', () {
      final accounting = DegreePlan(
        const AcademicProfileState(minorDepartment: 'Accounting'),
      );
      final management = DegreePlan(
        const AcademicProfileState(
          majorDepartment: 'Management',
          minorDepartment: 'Finance',
        ),
      );
      expect(accounting.targets.fold<int>(0, (a, b) => a + b), 130);
      expect(management.targets.fold<int>(0, (a, b) => a + b), 130);
      expect(
        accounting.courses.values.fold<int>(
          0,
          (sum, course) => sum + course.credits,
        ),
        130,
      );
      expect(
        management.courses.values.fold<int>(
          0,
          (sum, course) => sum + course.credits,
        ),
        130,
      );
    });

    test('every sub-specialisation within Management targets 130', () {
      expect(AcademixCoursesCatalog.mainSpecialization, 'Management');
      expect(AcademixCoursesCatalog.subSpecializations, [
        'Marketing',
        'Accounting',
        'Finance',
        'Supply Chain Management',
        'MIS',
      ]);
      for (final sub in AcademixCoursesCatalog.subSpecializations) {
        final plan = DegreePlan(AcademicProfileState(minorDepartment: sub));
        expect(plan.subSpecialization, sub);
        expect(plan.targets.fold<int>(0, (a, b) => a + b), 130, reason: sub);
        expect(plan.remaining(const {}), 130, reason: sub);
      }
    });

    test('legacy major values migrate to sub-specialisation', () {
      final migrated = AcademicProfileState.fromJson({
        'majorDepartment': 'Marketing',
        'minorDepartment': 'Management',
      });
      expect(migrated.majorDepartment, 'Management');
      expect(migrated.minorDepartment, 'Marketing');
      expect(
        AcademixCoursesCatalog.planCreditHours(
          major: 'Management',
          minor: 'Accounting',
        ),
        130,
      );
    });

    test('graduation project requires 85 earned credits', () {
      final plan = DegreePlan(
        const AcademicProfileState(minorDepartment: 'Accounting'),
      );
      final project = plan.courses['PC401']!;
      expect(project.credits, 1);
      expect(project.minEarnedCredits, 85);
      expect(plan.available(project, const {}), isFalse);
    });
  });
}
