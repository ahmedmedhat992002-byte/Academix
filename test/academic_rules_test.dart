import 'package:acadmix_app/features/onboarding/data/academix_courses_catalog.dart';
import 'package:acadmix_app/features/onboarding/data/models/academic_course.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GPA and completed credits', () {
    test('credit-weighted GPA includes F attempts; completed excludes F', () {
      // HUM101 3cr A+ = 12, HUM102 2cr B = 6, MIS101 3cr F = 0 => 18/8.
      const state = AcademicProfileState(
        passedCoursesWithGrades: {'HUM101': 'A+', 'HUM102': 'B', 'MIS101': 'F'},
      );
      expect(state.cumulativeGpa, 2.25);
      expect(state.completedCredits, 5);
      expect(state.graduationCreditHours, 130);
      expect(state.remainingCreditHours, 125);
    });

    test('empty record has zero GPA and the full 130 hours remaining', () {
      const state = AcademicProfileState();
      expect(state.cumulativeGpa, 0);
      expect(state.completedCredits, 0);
      expect(state.remainingCreditHours, 130);
    });
  });

  group('prerequisites', () {
    final reportWriting = AcademixCoursesCatalog.allCourses.firstWhere(
      (c) => c.code == 'MIS201',
    );

    test('all prerequisites must be passed, D counts as a pass', () {
      const ready = AcademicProfileState(
        passedCoursesWithGrades: {'MIS101': 'D', 'HUM101': 'C', 'HUM102': 'B'},
      );
      expect(ready.meetsPrerequisites(reportWriting), isTrue);

      const failedOne = AcademicProfileState(
        passedCoursesWithGrades: {'MIS101': 'F', 'HUM101': 'C', 'HUM102': 'B'},
      );
      expect(failedOne.meetsPrerequisites(reportWriting), isFalse);
      expect(failedOne.hasPassed('MIS101'), isFalse);
    });

    test('minimum earned credits are enforced', () {
      const course = AcademicCourse(
        code: 'TST401',
        nameEn: 'Capstone',
        nameAr: 'مشروع',
        credits: 3,
        category: 'Major',
        minEarnedCredits: 6,
      );
      const fiveCredits = AcademicProfileState(
        passedCoursesWithGrades: {'HUM101': 'A', 'HUM102': 'A'},
      );
      expect(fiveCredits.completedCredits, 5);
      expect(fiveCredits.meetsPrerequisites(course), isFalse);

      const eightCredits = AcademicProfileState(
        passedCoursesWithGrades: {'HUM101': 'A', 'HUM102': 'A', 'MIS101': 'A'},
      );
      expect(eightCredits.meetsPrerequisites(course), isTrue);
    });
  });

  group('credit load limits', () {
    AcademicProfileState withCourses(int count, {int semester = 1}) {
      return AcademicProfileState(
        academicYear: 'Sophomore (Year 2)',
        currentSemesterNumber: semester,
        // Unknown codes fall back to 3 credits each in the profile state.
        currentTermCourseCodes: {for (var i = 0; i < count; i++) 'TST10$i'},
      );
    }

    test(
      'regular term: 6 is normal, below 6 underloaded, over 19 overloaded',
      () {
        expect(withCourses(2).currentTermCredits, 6);
        expect(withCourses(2).isCreditLoadNormal, isTrue);
        expect(withCourses(1).isUnderloaded, isTrue);
        expect(withCourses(6).isCreditLoadNormal, isTrue); // 18 credits
        expect(withCourses(7).currentTermCredits, 21);
        expect(withCourses(7).isOverloaded, isTrue);
        expect(withCourses(7).regularLimit, 19);
        expect(withCourses(7).graduationLimit, 21);
      },
    );

    test('summer term limits are 9 regular and 11 graduation', () {
      expect(withCourses(3, semester: 3).isCreditLoadNormal, isTrue);
      expect(withCourses(4, semester: 3).isOverloaded, isTrue);
      expect(withCourses(4, semester: 3).regularLimit, 9);
      expect(withCourses(4, semester: 3).graduationLimit, 11);
      expect(withCourses(1, semester: 3).isUnderloaded, isFalse);
    });
  });
}
