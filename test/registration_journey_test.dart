import 'dart:convert';

import 'package:acadmix_app/core/config/supabase_config.dart';
import 'package:acadmix_app/core/import/csv_import.dart';
import 'package:acadmix_app/core/services/university_database_service.dart';
import 'package:acadmix_app/features/staff/presentation/staff_student_directory.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> studentRecord({
  required String id,
  required String level,
  required String status,
  List<String> courses = const ['MIS101'],
}) {
  return {
    'id': id,
    'owner': id,
    'name': 'Student $id',
    'email': '$id@example.invalid',
    'major': 'MIS',
    'level': level,
    'gpa': 3.0,
    'courses': courses,
    'status': status,
    'advisor': '',
    'attendance': '—',
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SupabaseConfig.demo = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() => SupabaseConfig.demo = false);

  group('student-Adviser-Admin registration journey (local)', () {
    test('year-2 submission is approved by Adviser and audit-logged', () async {
      final service = UniversityDatabaseService.instance;
      await service.saveOrUpdateStudent(
        studentId: 'S2',
        name: 'Student S2',
        email: 'S2@example.invalid',
        major: 'MIS',
        gpa: 3.0,
        currentCourses: const ['MIS101', 'HUM101'],
        level: 'Sophomore (Year 2)',
        approvalStatus: 'pending_adviser',
      );

      await service.updateStudentApprovalStatus('S2', 'approved');

      final students = await service.getAllStudents();
      expect(students.single['status'], 'approved');
      final audit = await service.getRegistrationAuditEvents();
      expect(
        audit.map((e) => e['kind']),
        contains('adviser_approve_registration'),
      );
    });

    test(
      'Adviser requests a revision with a reason; courses unchanged',
      () async {
        final service = UniversityDatabaseService.instance;
        final student = studentRecord(
          id: 'S3',
          level: 'Junior (Year 3)',
          status: 'pending_adviser',
          courses: const ['MIS101', 'HUM101'],
        );
        SharedPreferences.setMockInitialValues({
          'real_registered_students_db': jsonEncode([student]),
        });

        await service.requestRevision(
          student,
          'MIS101',
          'HUM102',
          'Prerequisite not met',
        );

        final students = await service.getAllStudents();
        expect(students.single['status'], 'revision_requested');
        expect(students.single['courses'], ['MIS101', 'HUM101']);
        final audit = await service.getRegistrationAuditEvents();
        expect(audit.single['kind'], 'adviser_request_revision');
        expect(audit.single['reason'], 'Prerequisite not met');
      },
    );

    test('first year is Admin-final; Adviser cannot approve it', () async {
      final service = UniversityDatabaseService.instance;
      final student = studentRecord(
        id: 'S1',
        level: 'Freshman (Year 1)',
        status: 'draft',
        courses: const [],
      );
      SharedPreferences.setMockInitialValues({
        'real_registered_students_db': jsonEncode([student]),
      });

      await service.adminRegisterFirstYear(
        student: student,
        courseCodes: const ['MIS101', 'HUM101'],
      );

      var students = await service.getAllStudents();
      expect(students.single['status'], 'admin_registered');
      expect(students.single['courses'], ['MIS101', 'HUM101']);

      expect(
        () => service.updateStudentApprovalStatus('S1', 'approved'),
        throwsA(anything),
      );
      students = await service.getAllStudents();
      expect(students.single['status'], 'admin_registered');
    });

    test('Admin assigns Adviser and later profile saves preserve it', () async {
      final service = UniversityDatabaseService.instance;
      final student = studentRecord(
        id: 'S4',
        level: 'Sophomore (Year 2)',
        status: 'pending_adviser',
      );
      SharedPreferences.setMockInitialValues({
        'real_registered_students_db': jsonEncode([student]),
      });

      await service.assignAdviser(student: student, adviserName: 'Dr Adviser');
      await service.saveOrUpdateStudent(
        studentId: 'S4',
        name: 'Student S4',
        email: 'S4@example.invalid',
        major: 'MIS',
        gpa: 3.2,
        currentCourses: const ['MIS101'],
        level: 'Sophomore (Year 2)',
        approvalStatus: 'pending_adviser',
      );

      final students = await service.getAllStudents();
      expect(students.single['advisor'], 'Dr Adviser');
      final audit = await service.getRegistrationAuditEvents();
      expect(audit.map((e) => e['kind']), contains('admin_assign_adviser'));
    });

    test('imported attendance is readable for the student', () async {
      final service = UniversityDatabaseService.instance;
      final student = studentRecord(
        id: 'S5',
        level: 'Sophomore (Year 2)',
        status: 'approved',
      );
      SharedPreferences.setMockInitialValues({
        'real_registered_students_db': jsonEncode([student]),
      });

      final rows = await service.getStudentAttendance(
        'S5',
        const ['MIS101'],
      );
      expect(rows.single['held'], 0);

      final preview = CsvImport.parseAttendance(
        'student_id,course_code,held,attended\nS5,MIS101,10,9\n',
      );
      expect(preview.canImport, isTrue);
      await service.importAttendance(preview.rows);

      final imported = await service.getStudentAttendance(
        'S5',
        const ['MIS101'],
      );
      expect(imported.single['held'], 10);
      expect(imported.single['attended'], 9);
    });
  });

  group('staff directory Admin actions', () {
    Future<void> seedFirstYear() async {
      SharedPreferences.setMockInitialValues({
        'real_registered_students_db': jsonEncode([
          studentRecord(
            id: 'S1',
            level: 'Freshman (Year 1)',
            status: 'draft',
            courses: const [],
          ),
        ]),
      });
    }

    testWidgets('Admin sees register and assign actions for a first-year', (
      tester,
    ) async {
      await seedFirstYear();
      var registerTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StaffStudentDirectory(
              onAdminRegisterFirstYear: (_) async => registerTapped = true,
              onAdminOverride: (_) async {},
              onAssignAdviser: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Student S1'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.text('Register first-year courses (Admin)'), findsOneWidget);
      expect(find.text('Assign Adviser'), findsOneWidget);
      await tester.tap(find.text('Register first-year courses (Admin)'));
      await tester.pumpAndSettle();
      expect(registerTapped, isTrue);
    });

    testWidgets('Adviser directory has no Admin actions', (tester) async {
      await seedFirstYear();
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: StaffStudentDirectory())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Student S1'), findsOneWidget);
      expect(find.byIcon(Icons.more_vert), findsNothing);
    });
  });
}
