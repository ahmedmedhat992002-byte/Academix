import 'dart:convert';

import '../../../core/admin/admin_overrides_service.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/services/announcements_service.dart';
import '../../onboarding/data/academix_courses_catalog.dart';
import '../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../timetable/data/official_exam_schedule.dart';
import 'ai_advising_service.dart';

/// Sends one chat request to the `academix-chat` Edge Function and
/// returns the raw response payload. Injectable for tests.
typedef AcademixChatInvoker = Future<Object?> Function(
  Map<String, dynamic> body,
);

/// Real-model chatbot path: Gemini Flash-Lite behind the Supabase Edge
/// Function `academix-chat`.
///
/// The Gemini API key lives only in the `GEMINI_API_KEY` secret on
/// Supabase; it is never present in the app. Every failure mode here
/// (function not deployed yet, secret not added yet, quota, offline,
/// timeout, malformed reply) returns null so the caller silently falls
/// back to the on-device [AiAdvisingService] engine and the student
/// never sees an error.
class GeminiChatService {
  GeminiChatService({
    AcademixChatInvoker? invoker,
    this.timeout = const Duration(seconds: 20),
  }) : _invoker = invoker ?? _invokeEdgeFunction;

  static final GeminiChatService instance = GeminiChatService();

  final AcademixChatInvoker _invoker;
  final Duration timeout;

  static Future<Object?> _invokeEdgeFunction(
    Map<String, dynamic> body,
  ) async {
    final client = SupabaseConfig.client;
    if (client == null) return null;
    // The Edge Function requires a signed-in user; without a session it
    // would only answer 401, so skip the round trip entirely.
    if (client.auth.currentSession == null) return null;
    final response = await client.functions.invoke(
      'academix-chat',
      body: body,
    );
    return response.data;
  }

  /// Returns the model reply, or null when the remote path is
  /// unavailable for any reason and the local engine should answer.
  Future<String?> tryReply({
    required String message,
    required AcademicProfileState profile,
    required List<ChatMessage> history,
    DateTime? now,
  }) async {
    final query = message.trim();
    if (query.isEmpty) return null;
    try {
      final data = await _invoker(<String, dynamic>{
        'message': query.length > 1000 ? query.substring(0, 1000) : query,
        'context': buildContext(profile, now: now),
        'history': buildHistory(history, query),
      }).timeout(timeout);
      if (data is Map) {
        final reply = data['reply'];
        if (reply is String && reply.trim().isNotEmpty) {
          return reply.trim();
        }
      }
      return null;
    } catch (_) {
      // 503 gemini_not_configured, 429 quota/rate limit, offline,
      // timeout, function missing: all fall back silently.
      return null;
    }
  }

  /// Sends a structured analytics tool request (`mode: 'tool'`) to the
  /// `academix-chat` Edge Function. Returns the raw reply string, or null
  /// when the remote path is unavailable so the caller falls back locally.
  Future<String?> tryToolReply({
    required String tool,
    required Map<String, dynamic> input,
    required AcademicProfileState profile,
    DateTime? now,
  }) async {
    try {
      final data = await _invoker(<String, dynamic>{
        'mode': 'tool',
        'tool': tool,
        'input': input,
        'context': buildContext(profile, now: now),
      }).timeout(timeout);
      if (data is Map) {
        final reply = data['reply'];
        if (reply is String && reply.trim().isNotEmpty) {
          return reply.trim();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Calls [tryToolReply] and parses the JSON object response, stripping
  /// optional markdown code fences. Returns null on any failure.
  Future<Map<String, dynamic>?> tryToolJson({
    required String tool,
    required Map<String, dynamic> input,
    required AcademicProfileState profile,
    DateTime? now,
  }) async {
    final raw = await tryToolReply(
      tool: tool,
      input: input,
      profile: profile,
      now: now,
    );
    if (raw == null) return null;
    try {
      var cleaned = raw.trim();
      if (cleaned.startsWith('```')) {
        cleaned = cleaned
            .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
            .replaceFirst(RegExp(r'\s*```$'), '')
            .trim();
      }
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Minimal real-data context for the model. Deliberately excludes the
  /// student's name, id and any contact details.
  static String buildContext(AcademicProfileState profile, {DateTime? now}) {
    final clock = now ?? DateTime.now();
    final lines = <String>[
      'السنة الدراسية: ${profile.academicYear}، الفصل الحالي: ${profile.currentSemesterNumber}',
      'التخصص الرئيسي: ${profile.majorDepartment}، التخصص الفرعي: ${profile.minorDepartment}',
      'الساعات المنجزة: ${profile.completedCredits} من ${profile.graduationCreditHours}، المتبقية للتخرج: ${profile.remainingCreditHours}',
      'المعدل التراكمي GPA: ${profile.cumulativeGpa.toStringAsFixed(2)}',
      'حالة التسجيل: ${profile.registrationStatus.name}',
    ];

    final approved = <String>[];
    final approvedNames = <String>[];
    for (final code in profile.approvedTermCourseCodes) {
      final matches =
          AcademixCoursesCatalog.allCourses.where((c) => c.code == code);
      if (matches.isEmpty) {
        approved.add(code);
      } else {
        final course = matches.first;
        approved.add('${course.code} ${course.nameEn} (${course.credits} ساعة)');
        approvedNames.add(course.nameEn);
      }
    }
    approved.sort();
    lines.add(
      approved.isEmpty
          ? 'المواد المسجلة والمعتمدة هذا الفصل: لا توجد مواد معتمدة بعد'
          : 'المواد المسجلة والمعتمدة هذا الفصل (${profile.approvedTermCredits} ساعة): ${approved.join('، ')}',
    );

    final pending = profile.pendingTermCourseCodes.toList()..sort();
    if (pending.isNotEmpty) {
      lines.add(
        'مواد قيد موافقة المرشد الأكاديمي (لم تُعتمد بعد): ${pending.join('، ')}',
      );
    }

    final rejected = profile.rejectedTermCourseCodes.toList()..sort();
    if (rejected.isNotEmpty) {
      lines.add('مواد مرفوضة من المرشد: ${rejected.join('، ')}');
    }

    final wantedExams = approvedNames
        .map((n) => n.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' '))
        .toSet();
    final exams = AdminOverridesService.effectiveExams
        .where((e) => wantedExams.contains(e.normalizedName))
        .where((e) => !clock.isAfter(e.date.add(const Duration(days: 1))))
        .toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.session.compareTo(b.session);
      });
    if (exams.isEmpty) {
      lines.add('الامتحانات القادمة لمواده المسجلة: لا توجد مواعيد ظاهرة في الجدول المنشور');
    } else {
      final shown = exams.take(6).map(
            (e) =>
                '${e.courseName}: ${e.date.day}/${e.date.month}/${e.date.year} ${e.timeRange}',
          );
      lines.add(
        'امتحانات مواده المسجلة (${OfficialExamSchedule.termLabelAr}): ${shown.join('؛ ')}',
      );
    }

    final announcements = AnnouncementsService.cachedStudentAnnouncements;
    if (announcements.isNotEmpty) {
      final items = announcements.take(4).map((a) {
        final d = '${a.createdAt.year}-${a.createdAt.month.toString().padLeft(2, '0')}-${a.createdAt.day.toString().padLeft(2, '0')}';
        return '${a.title} ($d)';
      });
      lines.add('أحدث الإعلانات المنشورة للطالب: ${items.join('؛ ')}');
    }

    final context = lines.join('\n');
    return context.length > 4000 ? context.substring(0, 4000) : context;
  }

  /// Last turns in the Edge Function's `{role, text}` shape. The modal
  /// passes the full message list including the just-sent user message;
  /// that duplicate tail is dropped because the function appends the
  /// current message itself.
  static List<Map<String, String>> buildHistory(
    List<ChatMessage> history,
    String currentMessage,
  ) {
    final items = List<ChatMessage>.from(history);
    if (items.isNotEmpty &&
        items.last.isUser &&
        items.last.text.trim() == currentMessage.trim()) {
      items.removeLast();
    }
    final recent =
        items.length > 8 ? items.sublist(items.length - 8) : items;
    return recent
        .where((m) => m.text.trim().isNotEmpty)
        .map(
          (m) => <String, String>{
            'role': m.isUser ? 'user' : 'model',
            'text': m.text.trim().length > 600
                ? m.text.trim().substring(0, 600)
                : m.text.trim(),
          },
        )
        .toList();
  }
}
