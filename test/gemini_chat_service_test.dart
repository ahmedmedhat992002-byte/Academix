import 'package:acadmix_app/core/registration/registration_policy.dart';
import 'package:acadmix_app/features/academic_copilot/data/ai_advising_service.dart';
import 'package:acadmix_app/features/academic_copilot/data/gemini_chat_service.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final profile = AcademicProfileState(
    studentName: 'Ahmed Medhat',
    studentId: 'SECRET-ID-123',
    academicYear: 'Freshman (Year 1)',
    currentTermCourseCodes: {'MGT101', 'ACC101'},
    passedCoursesWithGrades: {'MKT101': 'A'},
    registrationStatus: RegistrationStatus.adminRegistered,
  );
  final now = DateTime(2026, 12, 23);

  group('GeminiChatService context building', () {
    test('context carries real courses, credits and exams', () {
      final context = GeminiChatService.buildContext(profile, now: now);
      expect(context, contains('MGT101'));
      expect(context, contains('ACC101'));
      // MKT101 passed = 3 credits, so 127 of 130 remain.
      expect(context, contains('127'));
      expect(context, contains('130'));
      expect(context, contains('adminRegistered'));
      expect(context, contains('2/1/2027'));
    });

    test('context never leaks name or student id', () {
      final context = GeminiChatService.buildContext(profile, now: now);
      expect(context, isNot(contains('Ahmed')));
      expect(context, isNot(contains('SECRET-ID-123')));
    });
  });

  group('GeminiChatService history building', () {
    test('maps roles, caps at 8 and drops the duplicated current message',
        () {
      final history = <ChatMessage>[
        for (var i = 0; i < 10; i++)
          ChatMessage(
            text: 'msg $i',
            isUser: i.isEven,
            timestamp: now,
          ),
        ChatMessage(text: 'سؤال جديد', isUser: true, timestamp: now),
      ];
      final built = GeminiChatService.buildHistory(history, 'سؤال جديد');
      expect(built.length, 8);
      expect(built.last['text'], 'msg 9');
      expect(built.first['role'], 'user');
      expect(built[1]['role'], 'model');
    });
  });

  group('GeminiChatService fallback path', () {
    test('returns the model reply when the function answers', () async {
      Map<String, dynamic>? sent;
      final service = GeminiChatService(
        invoker: (body) async {
          sent = body;
          return {'reply': '  رد المودل  ', 'model': 'gemini-3.5-flash-lite'};
        },
      );
      final reply = await service.tryReply(
        message: 'عامل ايه؟',
        profile: profile,
        history: const [],
        now: now,
      );
      expect(reply, 'رد المودل');
      expect(sent?['message'], 'عامل ايه؟');
      expect(sent?['context'], contains('MGT101'));
      expect(sent?['history'], isEmpty);
    });

    test('function error (503 not configured) falls back with null',
        () async {
      final service = GeminiChatService(
        invoker: (body) async => throw Exception('503 gemini_not_configured'),
      );
      final reply = await service.tryReply(
        message: 'اقرب امتحان امتي؟',
        profile: profile,
        history: const [],
        now: now,
      );
      expect(reply, isNull);
      // The local engine still answers the same question offline.
      final local = AiAdvisingService.instance.generateResponse(
        query: 'اقرب امتحان امتي؟',
        profile: profile,
        isArabic: true,
        now: now,
      );
      expect(local.text, contains('2/1/2027'));
    });

    test('error payload and empty reply fall back with null', () async {
      final errorService = GeminiChatService(
        invoker: (body) async => {'error': 'quota_exceeded'},
      );
      expect(
        await errorService.tryReply(
          message: 'hi',
          profile: profile,
          history: const [],
          now: now,
        ),
        isNull,
      );
      final emptyService = GeminiChatService(
        invoker: (body) async => {'reply': '   '},
      );
      expect(
        await emptyService.tryReply(
          message: 'hi',
          profile: profile,
          history: const [],
          now: now,
        ),
        isNull,
      );
    });

    test('timeout falls back with null', () async {
      final service = GeminiChatService(
        invoker: (body) => Future<Object?>.delayed(
          const Duration(seconds: 5),
          () => {'reply': 'late'},
        ),
        timeout: const Duration(milliseconds: 50),
      );
      final reply = await service.tryReply(
        message: 'hi',
        profile: profile,
        history: const [],
        now: now,
      );
      expect(reply, isNull);
    });
  });
}
