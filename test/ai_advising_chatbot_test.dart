import 'package:acadmix_app/core/registration/registration_policy.dart';
import 'package:acadmix_app/features/academic_copilot/data/ai_advising_service.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final profile = AcademicProfileState(
    studentName: 'Ahmed Medhat',
    academicYear: 'Freshman (Year 1)',
    currentTermCourseCodes: {'MGT101', 'ACC101'},
    passedCoursesWithGrades: {'MKT101': 'A'},
    registrationStatus: RegistrationStatus.adminRegistered,
  );
  final now = DateTime(2026, 12, 23);

  String ask(String query, {List<ChatMessage> history = const []}) {
    return AiAdvisingService.instance
        .generateResponse(
          query: query,
          profile: profile,
          isArabic: true,
          history: history,
          now: now,
        )
        .text;
  }

  group('AiAdvisingService answers anything', () {
    test('greets in Egyptian Arabic', () {
      expect(ask('السلام عليكم'), contains('أهلاً'));
      expect(ask('عامل ايه؟'), isNotEmpty);
    });

    test('answers in English when asked in English', () {
      final reply = ask('When is my nearest exam?');
      expect(reply, contains('Principles of Management'));
      expect(reply, contains('2/1/2027'));
    });

    test('nearest exam uses the real schedule and registered courses', () {
      final reply = ask('اقرب امتحان امتي؟');
      expect(reply, contains('Principles of Management'));
      expect(reply, contains('2/1/2027'));
    });

    test('lists all my exams with dates', () {
      final reply = ask('جدول امتحاناتي كله');
      expect(reply, contains('Principles of Management'));
      expect(reply, contains('Principles of Accounting 1'));
      expect(reply, contains('14/1/2027'));
    });

    test('lists current courses from the profile', () {
      final reply = ask('موادي ايه الترم ده؟');
      expect(reply, contains('MGT101'));
      expect(reply, contains('ACC101'));
    });

    test('credits remaining come from real completed credits', () {
      // MKT101 passed = 3 credits, so 127 remain of 130.
      expect(ask('باقيلي كام ساعة؟'), contains('127'));
    });

    test('registration status reflects admin registration', () {
      expect(ask('حالة تسجيلي ايه؟'), contains('Admin'));
    });

    test('course by code and by Arabic name with typo tolerance', () {
      expect(ask('MGT101'), contains('مبادئ الإدارة'));
      expect(ask('مبادى الاداره'), contains('MGT101'));
    });

    test('small talk, thanks and jokes get real replies', () {
      expect(ask('شكرا ليك'), contains('العفو'));
      expect(ask('قول نكتة'), isNotEmpty);
      expect(ask('انا تعبت وزهقت'), contains('130'));
    });

    test('out of scope still answers and redirects', () {
      final reply = ask('ايه اخبار الطقس بكرة؟');
      expect(reply, contains('امتحان'));
      expect(ask('مين كسب الماتش؟'), isNotEmpty);
    });

    test('simple arithmetic', () {
      expect(ask('كام 130-67؟'), contains('63'));
    });

    test('follow-up uses conversation context', () {
      final history = [
        ChatMessage(
          text: 'اقرب امتحان امتي؟',
          isUser: true,
          timestamp: now,
        ),
        ChatMessage(
          text: ask('اقرب امتحان امتي؟'),
          isUser: false,
          timestamp: now,
        ),
      ];
      final reply = ask('وبعدين؟', history: history);
      expect(reply, contains('Principles of Accounting 1'));
    });

    test('graduation and capstone use the 130/85 rules', () {
      expect(ask('هتخرج امتي؟'), contains('130'));
      expect(ask('مشروع التخرج بيبدأ امتي؟'), contains('85'));
    });

    test('never mentions a university name', () {
      for (final q in ['موادي ايه؟', 'انت مين؟', 'التطبيق بيعمل ايه؟']) {
        expect(ask(q), isNot(contains('EELU')));
      }
    });
  });
}
