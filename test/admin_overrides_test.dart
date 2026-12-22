import 'package:acadmix_app/core/admin/admin_overrides_service.dart';
import 'package:acadmix_app/features/onboarding/data/academix_courses_catalog.dart';
import 'package:acadmix_app/features/timetable/data/official_exam_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AdminOverridesService.load();
    await AdminOverridesService.resetExams();
    await AdminOverridesService.resetPlansAndCourses();
  });

  test(
    'admin exam edits replace official schedule and reset restores',
    () async {
      expect(AdminOverridesService.effectiveExams.length, 58);
      await AdminOverridesService.saveExams([
        OfficialExam(
          date: DateTime(2027, 2, 1),
          session: 1,
          courseName: 'Edited Exam',
        ),
      ]);
      expect(
        AdminOverridesService.effectiveExams.single.courseName,
        'Edited Exam',
      );
      await AdminOverridesService.resetExams();
      expect(AdminOverridesService.effectiveExams.length, 58);
    },
  );

  test('admin course and plan edits apply to catalog lookups', () async {
    final before = AcademixCoursesCatalog.getCoursesForSemester(
      year: 1,
      semester: 1,
      major: 'Accounting',
    );
    expect(before, isNotEmpty);
    final first = before.first;
    await AdminOverridesService.saveCourse(
      code: first.code,
      nameEn: 'Edited Name',
      nameAr: 'اسم معدل',
      credits: 9,
      category: first.category,
      department: first.department,
      isNew: false,
    );
    expect(AcademixCoursesCatalog.courseByCode(first.code)?.credits, 9);

    await AdminOverridesService.savePlanCodes('Accounting', 1, 1, [first.code]);
    final after = AcademixCoursesCatalog.getCoursesForSemester(
      year: 1,
      semester: 1,
      major: 'Accounting',
    );
    expect(after.map((c) => c.code), [first.code]);

    await AdminOverridesService.resetPlansAndCourses();
    expect(AcademixCoursesCatalog.courseByCode(first.code)?.credits, first.credits);
  });
}
