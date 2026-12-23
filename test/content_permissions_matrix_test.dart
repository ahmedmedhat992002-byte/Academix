import 'package:acadmix_app/core/admin/admin_overrides_service.dart';
import 'package:acadmix_app/core/config/supabase_config.dart';
import 'package:acadmix_app/core/registration/registration_policy.dart';
import 'package:acadmix_app/core/services/university_database_service.dart';
import 'package:acadmix_app/features/academic_copilot/data/gemini_chat_service.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:acadmix_app/features/timetable/data/official_exam_schedule.dart';
import 'package:acadmix_app/shared/widgets/office_hours_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SupabaseConfig.demo = true;
    SharedPreferences.setMockInitialValues({});
    await AdminOverridesService.load();
    await AdminOverridesService.resetExams();
  });

  tearDown(() async {
    await AdminOverridesService.resetExams();
    SupabaseConfig.demo = false;
  });

  group('Content permissions matrix', () {
    test('only Admin can edit official content; Advisor and Student cannot', () {
      expect(AdminOverridesService.canEditOfficialContent('Admin'), isTrue);
      expect(AdminOverridesService.canEditOfficialContent('Advisor'), isFalse);
      expect(AdminOverridesService.canEditOfficialContent('Student'), isFalse);
    });

    test(
      'draft official exam schedule is hidden from student & chatbot; published exam is used in chatbot',
      () async {
        await AdminOverridesService.saveExams([
          OfficialExam(
            date: DateTime(2027, 3, 15),
            session: 1,
            courseName: 'Principles of Management',
          ),
        ], status: 'draft');
        // Admin sees draft
        expect(
          AdminOverridesService.effectiveExamsForRole('Admin').single.date.month,
          3,
        );

        // Student does not see unpublished draft
        expect(
          AdminOverridesService.effectiveExamsForRole('Student').length,
          OfficialExamSchedule.exams.length,
        );

        // Admin publishes -> Student & Chatbot immediately see the published exam
        await AdminOverridesService.saveExams([
          OfficialExam(
            date: DateTime(2027, 3, 15),
            session: 1,
            courseName: 'Principles of Management',
          ),
        ], status: 'published');

        const profile = AcademicProfileState(
          academicYear: 'Sophomore (Year 2)',
          currentTermCourseCodes: {'MGT101'},
          registrationStatus: RegistrationStatus.approved,
        );
        final ctx = GeminiChatService.buildContext(
          profile,
          now: DateTime(2026, 12, 23),
        );
        expect(ctx, contains('15/3/2027'));
      },
    );

    test('office hours: student cannot write; draft hidden from student', () async {
      final service = UniversityDatabaseService.instance;
      expect(
        () => service.saveAdvisorOfficeHour(
          title: 'Hack',
          dayName: 'Sunday',
          timeRange: '10:00 - 12:00',
          roleOverride: 'Student',
        ),
        throwsStateError,
      );

      await service.saveAdvisorOfficeHour(
        title: 'Published Advising',
        dayName: 'Sunday',
        timeRange: '10:00 - 12:00',
        status: 'published',
        roleOverride: 'Advisor',
        userIdOverride: 'adv-1',
      );
      await service.saveAdvisorOfficeHour(
        title: 'Draft Advising',
        dayName: 'Monday',
        timeRange: '12:00 - 14:00',
        status: 'draft',
        roleOverride: 'Advisor',
        userIdOverride: 'adv-1',
      );

      final studentView = await service.getAdvisorOfficeHours(
        role: 'Student',
        userId: 'stu-1',
      );
      expect(studentView.map((e) => e['title']), ['Published Advising']);

      final advisorView = await service.getAdvisorOfficeHours(
        role: 'Advisor',
        userId: 'adv-1',
      );
      expect(advisorView.length, 2);
    });

    testWidgets('OfficeHoursBoard is view-only for Student', (tester) async {
      await UniversityDatabaseService.instance.saveAdvisorOfficeHour(
        title: 'Office Hour A',
        dayName: 'Tuesday',
        timeRange: '11:00 - 13:00',
        status: 'published',
        roleOverride: 'Advisor',
        userIdOverride: 'adv-1',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OfficeHoursBoard(role: 'Student', userId: 'stu-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Office Hour A'), findsOneWidget);
      expect(find.text('Add Slot'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });
  });
}
