import 'package:acadmix_app/features/onboarding/presentation/screens/academic_setup_screen.dart';
import 'package:acadmix_app/features/dashboard/presentation/widgets/weekly_timetable_modal.dart';
import 'package:acadmix_app/features/onboarding/data/academix_courses_catalog.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:acadmix_app/features/recommendations/presentation/screens/recommendations_hub_screen.dart';
import 'package:acadmix_app/features/academic_copilot/presentation/widgets/prerequisite_gap_detector_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Course impact compares an unsubmitted plan without changing earned grades',
    () {
      const state = AcademicProfileState(passedCoursesWithGrades: {'MGT101': 'B'});
      expect(state.newlySatisfiedPrerequisites({'BIS201'}), contains('BIS304'));
      expect(state.newlySatisfiedPrerequisites({}), isNot(contains('BIS304')));
      expect(state.hasPassed('BIS201'), isFalse);
      expect(
        state
            .copyWith(passedCoursesWithGrades: {'BIS201': 'A'})
            .newlySatisfiedPrerequisites({'BIS201'}),
        isNot(contains('BIS304')),
      );
    },
  );

  test(
    'Eligibility respects every year, term and major without duplicate or future courses',
    () {
      for (final major in [
        'MIS',
        'Accounting',
        'Management',
        'Finance',
        'Marketing',
        'E-Commerce',
      ]) {
        for (var year = 1; year <= 4; year++) {
          for (var term = 1; term <= 2; term++) {
            final previous = AcademixCoursesCatalog.getPreviousExpectedCourses(
              currentYear: year,
              currentSemester: term,
              major: major,
              minor: 'MIS',
            );
            final profile = AcademicProfileState(
              academicYear: 'Year $year',
              currentSemesterNumber: term,
              majorDepartment: major,
              passedCoursesWithGrades: {for (final c in previous) c.code: 'B'},
            );
            final eligible = profile.eligibleTermCourses;
            final designated = profile.designatedTermCourses
                .map((c) => c.code)
                .toSet();
            expect(eligible.map((c) => c.code).toSet().length, eligible.length);
            for (final course in eligible) {
              expect(
                designated.contains(course.code),
                isTrue,
                reason: '$major/$year/$term/${course.code}',
              );
              expect(profile.hasPassed(course.code), isFalse);
              expect(profile.meetsPrerequisites(course), isTrue);
            }
          }
        }
      }
    },
  );

  test(
    'Missing and failed prerequisites block registration; no made-up summer offerings',
    () {
      const profile = AcademicProfileState(
        currentSemesterNumber: 2,
        passedCoursesWithGrades: {'ACC101': 'F'},
      );
      expect(
        profile.eligibleTermCourses.map((c) => c.code),
        isNot(contains('ACC102')),
      );
      expect(
        profile
            .copyWith(passedCoursesWithGrades: {'ACC101': 'B'})
            .eligibleTermCourses
            .map((c) => c.code),
        contains('ACC102'),
      );
      expect(
        profile.copyWith(currentSemesterNumber: 3).eligibleTermCourses,
        isEmpty,
      );
    },
  );

  test(
    'Changing year retains grades and rejects stale, passed and unknown selections',
    () async {
      final cubit = AcademicProfileCubit();
      cubit.updatePersonalInfo(
        name: 'Test',
        id: '20260003',
        year: 'Sophomore (Year 2)',
        advisor: '',
      );
      cubit.updateCourseGrade('MGT101', 'A');
      cubit.setAllCurrentTermCourses(['MGT101', 'ACC101', 'PC401', 'fake']);
      expect(cubit.state.currentTermCourseCodes, {'ACC101'});
      cubit.applyYearSemesterDefaults(
        year: 'Year 2',
        semester: 1,
        major: 'Management',
      );
      expect(cubit.state.passedCoursesWithGrades['MGT101'], 'A');
      expect(cubit.state.currentTermCourseCodes, isNot(contains('MGT301')));
      await cubit.close();
    },
  );

  testWidgets('Hub details add and remove the real course in the shared plan', (
    tester,
  ) async {
    final cubit = AcademicProfileCubit();
    cubit.updatePersonalInfo(
      name: 'Test Student',
      id: '20260002',
      year: 'Sophomore (Year 2)',
      advisor: '',
      major: 'Management',
      minor: 'MIS',
      semesterNumber: 1,
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: AcademicRecommendationsHubScreen()),
      ),
    );
    expect(find.textContaining('BIS-402'), findsNothing);
    expect(find.textContaining('GPA Boost'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('info-MGT101')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('details-enroll-MGT101')),
    );
    await tester.tap(find.byKey(const ValueKey('details-enroll-MGT101')));
    await tester.pumpAndSettle();
    expect(cubit.state.currentTermCourseCodes, {'MGT101'});
    await tester.ensureVisible(find.byKey(const ValueKey('enroll-MGT101')));
    await tester.tap(find.byKey(const ValueKey('enroll-MGT101')));
    await tester.pumpAndSettle();
    expect(cubit.state.currentTermCourseCodes, isEmpty);
    await tester.enterText(find.byType(TextField), 'PC401');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('recommendation-PC401')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Prerequisite view uses the real course and actual transcript', (
    tester,
  ) async {
    final cubit = AcademicProfileCubit();
    cubit.updateCourseGrade('ACC101', 'F');
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(
          home: Scaffold(
            body: PrerequisiteGapDetectorModal(currentCourseCode: 'ACC102'),
          ),
        ),
      ),
    );
    expect(find.textContaining('ACC101'), findsWidgets);
    expect(find.text('Not passed (F)'), findsOneWidget);
    expect(find.textContaining('SQL'), findsNothing);
  });

  testWidgets(
    'Current Semester shows eligible courses and keeps the full catalog hidden',
    (tester) async {
      final cubit = AcademicProfileCubit();
      cubit.updateCurrentSemester(2);
      cubit.updateCourseGrade('ACC101', 'B');
      addTearDown(cubit.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: const MaterialApp(home: AcademicSetupScreen()),
        ),
      );
      await tester.tap(find.text('3. Current Semester'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ACC102'), findsWidgets);
      expect(find.textContaining('PRJ401'), findsNothing);
      expect(find.text('All Courses'), findsNothing);
      final displayed = find
          .byType(CheckboxListTile)
          .evaluate()
          .map((element) => (element.widget as CheckboxListTile).title)
          .toList();
      expect(displayed, isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Timetable does not fabricate exam dates or sample courses', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WeeklyTimetableModal(profileState: AcademicProfileState()),
        ),
      ),
    );
    expect(find.textContaining('not been imported'), findsOneWidget);
    expect(find.textContaining('May'), findsNothing);
    expect(find.textContaining('MIS303'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
