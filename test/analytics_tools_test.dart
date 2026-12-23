import 'package:acadmix_app/core/registration/registration_policy.dart';
import 'package:acadmix_app/features/academic_copilot/data/analytics_tools_helper.dart';
import 'package:acadmix_app/features/academic_copilot/data/course_success_predictor_service.dart';
import 'package:acadmix_app/features/academic_copilot/data/gemini_chat_service.dart';
import 'package:acadmix_app/features/academic_copilot/presentation/widgets/final_grade_calculator_modal.dart';
import 'package:acadmix_app/features/academic_copilot/presentation/widgets/lecture_quiz_ai_modal.dart';
import 'package:acadmix_app/features/academic_copilot/presentation/widgets/study_technique_modal.dart';
import 'package:acadmix_app/features/academic_copilot/presentation/widgets/tool_source_badge.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final baseProfile = AcademicProfileState(
    academicYear: 'Sophomore (Year 2)',
    currentSemesterNumber: 1,
    currentTermCourseCodes: const {'MGT101', 'ACC102'},
    passedCoursesWithGrades: const {'ACC101': 'A', 'MKT101': 'B+'},
    registrationStatus: RegistrationStatus.approved,
  );

  group('Tool 1: CourseSuccessPredictorService', () {
    test('prediction changes when coursework, study hours, and GPA change', () {
      final low = CourseSuccessPredictorService.instance.predict(
        courseCode: 'ACC102',
        profile: baseProfile,
        isArabic: true,
        targetGrade: 'A+',
        courseworkScoreOutOf50: 18,
        weeklyStudyHours: 2,
      );
      final high = CourseSuccessPredictorService.instance.predict(
        courseCode: 'ACC102',
        profile: baseProfile,
        isArabic: true,
        targetGrade: 'B',
        courseworkScoreOutOf50: 45,
        weeklyStudyHours: 10,
      );

      expect(high.probabilityPercent, greaterThan(low.probabilityPercent));
      expect(high.summaryAr, isNot(equals(low.summaryAr)));
    });
  });

  group('Tool 2: FinalGradeCalculation', () {
    test('computes exact required final score, secured, and impossible cases',
        () {
      final achievable = FinalGradeCalculation.compute(
        midtermScore: 15,
        quizzesScore: 15,
        attendanceScore: 10,
        finalExamMax: 50,
        targetPercent: 85,
      );
      expect(achievable.courseworkTotal, 40);
      expect(achievable.requiredInFinal, 45);
      expect(achievable.isAchievable, isTrue);
      expect(achievable.isAlreadySecured, isFalse);

      final secured = FinalGradeCalculation.compute(
        midtermScore: 20,
        quizzesScore: 20,
        attendanceScore: 10,
        finalExamMax: 50,
        targetPercent: 50,
      );
      expect(secured.courseworkTotal, 50);
      expect(secured.isAlreadySecured, isTrue);
      expect(secured.isAchievable, isTrue);

      final impossible = FinalGradeCalculation.compute(
        midtermScore: 8,
        quizzesScore: 10,
        attendanceScore: 5,
        finalExamMax: 50,
        targetPercent: 85,
      );
      expect(impossible.courseworkTotal, 23);
      expect(impossible.requiredInFinal, 62);
      expect(impossible.isAchievable, isFalse);
      expect(impossible.maxAttainableGrade, 'C+ (70%+)');
    });

    testWidgets('FinalGradeCalculatorModal updates required score interactively',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FinalGradeCalculatorModal(
              courseCode: 'MGT101',
              courseName: 'Principles of Management',
              profileState: baseProfile,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default sliders: 15 + 16 + 9 = 40.0 / 50; target A (85%) -> 45.0 / 50
      expect(find.text('40.0 / 50'), findsOneWidget);
      expect(find.text('45.0 / 50'), findsOneWidget);

      // Tap Pass (50%) chip -> target 50% -> 10.0 / 50
      await tester.ensureVisible(find.text('Pass (50%)'));
      await tester.tap(find.text('Pass (50%)'));
      await tester.pumpAndSettle();
      expect(find.text('10.0 / 50'), findsOneWidget);
    });
  });

  group('Tool 3: LocalQuizGenerator', () {
    test('generates 10 MCQs and varies across topics and runSeed', () {
      final run1 = LocalQuizGenerator.generate(
        courseCode: 'MGT101',
        courseName: 'Principles of Management',
        topic: 'Planning',
        difficulty: 'متوسط',
        runSeed: 1,
      );
      final run2 = LocalQuizGenerator.generate(
        courseCode: 'MGT101',
        courseName: 'Principles of Management',
        topic: 'Decision Making',
        difficulty: 'متقدم',
        runSeed: 2,
      );

      expect(run1.length, 10);
      expect(run2.length, 10);
      expect(
        run1.map((q) => q.questionAr).toList(),
        isNot(equals(run2.map((q) => q.questionAr).toList())),
      );
    });
  });

  group('Tool 5 & Tool 7 helpers', () {
    test('transitivePrerequisites resolves course prerequisites', () {
      final chain = AnalyticsToolsHelper.transitivePrerequisites('ACC102');
      expect(chain, contains('ACC101'));
    });

    test('StudyStyleDiagnosis varies with all 3 diagnostic answers', () {
      final theoryUrgent = StudyStyleDiagnosis.diagnoseLocal(
        isArabic: true,
        courseName: 'MGT101',
        nature: 0,
        timeLeft: 2,
        challenge: 0,
        termLoadCount: 4,
      );
      final mathEarly = StudyStyleDiagnosis.diagnoseLocal(
        isArabic: true,
        courseName: 'ACC102',
        nature: 2,
        timeLeft: 0,
        challenge: 2,
        termLoadCount: 6,
      );
      expect(theoryUrgent.methodTitle, isNot(equals(mathEarly.methodTitle)));
      expect(theoryUrgent.actionSteps, isNot(equals(mathEarly.actionSteps)));
    });
  });

  group('GeminiChatService tool mode & local fallback badge', () {
    test('tryToolJson parses fenced JSON and falls back with null on error',
        () async {
      final okService = GeminiChatService(
        invoker: (body) async {
          expect(body['mode'], 'tool');
          expect(body['tool'], 'study_style');
          return {
            'reply': '```json\n{"methodTitle":"Active Recall","steps":["S1"]}\n```',
          };
        },
      );
      final parsed = await okService.tryToolJson(
        tool: 'study_style',
        input: {'courseCode': 'MGT101'},
        profile: baseProfile,
      );
      expect(parsed?['methodTitle'], 'Active Recall');

      final failService = GeminiChatService(
        invoker: (_) async => throw Exception('offline'),
      );
      final fallback = await failService.tryToolJson(
        tool: 'study_style',
        input: {'courseCode': 'MGT101'},
        profile: baseProfile,
      );
      expect(fallback, isNull);
    });

    testWidgets('ToolSourceBadge renders Arabic local vs AI labels',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ToolSourceBadge(isAi: false, isArabic: true),
                ToolSourceBadge(isAi: true, isArabic: true),
              ],
            ),
          ),
        ),
      );
      expect(find.text('نتيجة محلية'), findsOneWidget);
      expect(find.text('تحليل ذكي (AI)'), findsOneWidget);
    });
  });
}
