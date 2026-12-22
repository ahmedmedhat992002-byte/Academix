import 'package:acadmix_app/core/backup/local_backup_service.dart';
import 'package:acadmix_app/core/catalog/course_catalog_search.dart';
import 'package:acadmix_app/core/export/csv_export.dart';
import 'package:acadmix_app/features/onboarding/data/academix_courses_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('catalog search and filters', () {
    final courses = AcademixCoursesCatalog.allCourses;

    test('query matches code and Arabic name', () {
      expect(
        CourseCatalogSearch.filter(courses, query: 'mis101').map((c) => c.code),
        contains('MIS101'),
      );
      expect(
        CourseCatalogSearch.filter(
          courses,
          query: 'الحاسبات',
        ).map((c) => c.code),
        contains('MIS101'),
      );
    });

    test('department, category, year and semester filters compose', () {
      final filtered = CourseCatalogSearch.filter(
        courses,
        department: 'General',
        category: 'General',
        yearLevel: 1,
      );
      expect(filtered, isNotEmpty);
      expect(
        filtered.every(
          (c) =>
              c.department == 'General' &&
              c.category == 'General' &&
              c.yearLevel == 1,
        ),
        isTrue,
      );
      final semester1 = CourseCatalogSearch.filter(courses, semester: 1);
      expect(semester1.every((c) => c.semester == 1), isTrue);
    });
  });

  group('CSV export', () {
    test('escapes commas, quotes and newlines and starts with a BOM', () {
      final csv = CsvExport.studentsReport([
        {
          'id': 'S1',
          'name': 'Ahmed "A", Jr\nLine',
          'email': 'a@example.invalid',
          'major': 'MIS',
          'level': 'Year 2',
          'gpa': 3.5,
          'status': 'approved',
          'advisor': 'Dr B',
          'attendance': '90%',
          'courses': ['MIS101', 'HUM101'],
        },
      ]);
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('"Ahmed ""A"", Jr\nLine"'));
      expect(csv, contains('MIS101 HUM101'));
    });

    test('audit report includes actor, decision and reason', () {
      final csv = CsvExport.auditReport([
        {
          'occurred_at': '2026-12-18T20:00:00',
          'kind': 'adviser_request_revision',
          'actor_role': 'adviser',
          'student_id': 'S1',
          'previous_status': 'pending_adviser',
          'new_status': 'revision_requested',
          'reason': 'Prerequisite missing',
        },
      ]);
      expect(csv, contains('adviser_request_revision'));
      expect(csv, contains('Prerequisite missing'));
    });
  });

  group('local backup', () {
    test('exports only allowlisted keys and restores them', () async {
      SharedPreferences.setMockInitialValues({
        'real_registered_students_db': '[]',
        'student_attendance_S1': '[]',
        'user_role_a@example.invalid': 'Admin',
        'registered_students_emails': ['a@example.invalid'],
      });
      const backup = LocalBackupService();
      final json = await backup.exportJson();
      expect(json, contains('real_registered_students_db'));
      expect(json, contains('student_attendance_S1'));
      expect(json, isNot(contains('user_role_')));
      expect(json, isNot(contains('registered_students_emails')));
      expect(backup.previewKeyCount(json), 2);

      SharedPreferences.setMockInitialValues({});
      expect(await backup.restoreJson(json), 2);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('real_registered_students_db'), '[]');
    });

    test('restore rejects disallowed keys and wrong formats', () {
      const backup = LocalBackupService();
      expect(
        () => backup.previewKeyCount(
          '{"app":"academix","formatVersion":1,'
          '"data":{"user_role_x":"Admin"}}',
        ),
        throwsFormatException,
      );
      expect(
        () => backup.previewKeyCount('{"app":"other","formatVersion":1}'),
        throwsFormatException,
      );
    });
  });
}
