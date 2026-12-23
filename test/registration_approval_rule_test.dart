import 'dart:convert';

import 'package:acadmix_app/core/config/supabase_config.dart';
import 'package:acadmix_app/core/registration/registration_policy.dart';
import 'package:acadmix_app/core/services/university_database_service.dart';
import 'package:acadmix_app/features/academic_copilot/data/ai_advising_service.dart';
import 'package:acadmix_app/features/academic_copilot/data/gemini_chat_service.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SupabaseConfig.demo = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() => SupabaseConfig.demo = false);

  group('Course registration approval rule (Ahmed rule)', () {
    test('first-year student cannot self-register; cubit blocks course edits',
        () {
      const y1 = AcademicProfileState(
        academicYear: 'Freshman (Year 1)',
        registrationStatus: RegistrationStatus.draft,
      );
      expect(y1.isFirstYear, isTrue);
      expect(y1.canSelfRegister, isFalse);

      final cubit = AcademicProfileCubit();
      cubit.toggleCurrentTermCourse('MGT101');
      expect(cubit.state.currentTermCourseCodes, isEmpty);
    });

    test('advisor first-year registration is approved immediately', () async {
      final service = UniversityDatabaseService.instance;
      final student = {
        'id': 'FY100',
        'owner': 'FY100',
        'name': 'First Year Student',
        'email': 'fy@example.invalid',
        'major': 'Management',
        'level': 'Freshman (Year 1)',
        'gpa': 0.0,
        'courses': <String>[],
        'status': 'draft',
      };
      SharedPreferences.setMockInitialValues({
        'real_registered_students_db': jsonEncode([student]),
      });

      await service.advisorRegisterFirstYear(
        student: student,
        courseCodes: const ['MGT101', 'ACC101'],
      );

      final students = await service.getAllStudents();
      expect(students.single['status'], 'approved');
      expect(students.single['courses'], ['MGT101', 'ACC101']);

      final profile = AcademicProfileState(
        academicYear: 'Freshman (Year 1)',
        currentTermCourseCodes: const {'MGT101', 'ACC101'},
        registrationStatus: RegistrationStatus.approved,
      );
      expect(profile.approvedTermCourseCodes, {'MGT101', 'ACC101'});
      expect(profile.pendingTermCourseCodes, isEmpty);
      expect(profile.approvedTermCredits, 6);
    });

    test(
      'year-2+ pending registration is excluded from enrolled/hours/chatbot until approved',
      () {
        const pendingProfile = AcademicProfileState(
          academicYear: 'Sophomore (Year 2)',
          currentTermCourseCodes: {'MGT101', 'ACC101'},
          registrationStatus: RegistrationStatus.pendingAdviser,
        );

        expect(pendingProfile.approvedTermCourseCodes, isEmpty);
        expect(pendingProfile.approvedTermCredits, 0);
        expect(pendingProfile.pendingTermCourseCodes, {'MGT101', 'ACC101'});

        final ctx = GeminiChatService.buildContext(
          pendingProfile,
          now: DateTime(2026, 12, 23),
        );
        expect(ctx, contains('لا توجد مواد معتمدة بعد'));
        expect(ctx, contains('قيد موافقة المرشد'));
        expect(ctx, contains('MGT101'));

        final localReply = AiAdvisingService.instance.generateResponse(
          query: 'موادي ايه الترم ده؟',
          profile: pendingProfile,
          isArabic: true,
          now: DateTime(2026, 12, 23),
        );
        expect(localReply.text, contains('قيد موافقة المرشد'));
      },
    );

    test(
      'rejection with reason is shown and excluded; per-course approval includes only approved',
      () async {
        final service = UniversityDatabaseService.instance;
        final student = {
          'id': 'SY200',
          'owner': 'SY200',
          'name': 'Second Year Student',
          'email': 'sy@example.invalid',
          'major': 'Management',
          'level': 'Sophomore (Year 2)',
          'gpa': 3.1,
          'courses': <String>['MGT101', 'ACC101'],
          'status': 'pending_adviser',
        };
        SharedPreferences.setMockInitialValues({
          'real_registered_students_db': jsonEncode([student]),
        });

        // Approve MGT101, reject ACC101 with reason
        final res1 = await service.advisorDecideRegistration(
          student: student,
          decision: 'approved',
          courseCode: 'MGT101',
        );
        expect(res1['status'], 'pending_adviser');

        student['course_decisions'] = res1['course_decisions'];
        final res2 = await service.advisorDecideRegistration(
          student: student,
          decision: 'rejected',
          courseCode: 'ACC101',
          reason: 'Schedule conflict',
        );
        expect(res2['status'], 'approved');

        final profile = AcademicProfileState(
          academicYear: 'Sophomore (Year 2)',
          currentTermCourseCodes: const {'MGT101', 'ACC101'},
          registrationStatus: RegistrationStatus.approved,
          courseDecisions: Map<String, Map<String, dynamic>>.from(
            (res2['course_decisions'] as Map).map(
              (k, v) => MapEntry(
                k.toString(),
                Map<String, dynamic>.from(v as Map),
              ),
            ),
          ),
        );

        expect(profile.approvedTermCourseCodes, {'MGT101'});
        expect(profile.rejectedTermCourseCodes, {'ACC101'});
        expect(profile.approvedTermCredits, 3);
        expect(profile.courseRejectionReason('ACC101'), 'Schedule conflict');
      },
    );
  });
}
