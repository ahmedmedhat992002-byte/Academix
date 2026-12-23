import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/onboarding/data/models/academic_course.dart';
import '../../features/timetable/data/official_exam_schedule.dart';
import '../config/supabase_config.dart';
import '../logging/app_logger.dart';

/// Admin-only edits to major study plans and the exam schedule.
///
/// The bundled catalog / official exam PDF stay the defaults. When an Admin
/// edits a plan course or an exam, the edited version is persisted locally AND
/// synced to Supabase (`college_settings`) so students and advisors see it.
class AdminOverridesService {
  AdminOverridesService._();

  static const String _examsKey = 'admin_exam_schedule_override_v1';
  static const String _examsStatusKey = 'admin_exam_schedule_status_v1';
  static const String _coursesKey = 'admin_course_overrides_v1';
  static const String _planKey = 'admin_plan_overrides_v1';

  /// Bumped after every save so open views can rebuild.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static List<OfficialExam>? _examsOverride;
  static String _examsStatus = 'published';
  static Map<String, Map<String, dynamic>> _courseOverrides = {};
  static Map<String, List<String>> _planOverrides = {};
  static bool _loaded = false;

  static bool get isLoaded => _loaded;
  static bool get hasExamOverride => _examsOverride != null;
  static String get examsStatus => _examsStatus;
  static bool get isExamsPublished => _examsStatus == 'published';

  static bool canEditOfficialContent(String role) =>
      role.trim().toLowerCase() == 'admin';

  static bool get _hasLiveSupabase =>
      !SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final examsJson = prefs.getString(_examsKey);
    if (examsJson != null) {
      _applyExamsList(jsonDecode(examsJson) as List);
    }
    _examsStatus = prefs.getString(_examsStatusKey) ?? 'published';
    final coursesJson = prefs.getString(_coursesKey);
    if (coursesJson != null) {
      _applyCoursesMap(coursesJson);
    }
    final planJson = prefs.getString(_planKey);
    if (planJson != null) {
      _applyPlanMap(planJson);
    }
    _loaded = true;
    await syncFromServer();
    revision.value++;
  }

  static Future<void> syncFromServer() async {
    if (!_hasLiveSupabase) return;
    final prefs = await SharedPreferences.getInstance();
    try {
      final examRows = await SupabaseConfig.client!
          .from('official_exam_schedules')
          .select('course_name, exam_date, session, status')
          .order('exam_date')
          .order('session');
      if ((examRows as List).isNotEmpty) {
        final mapped = [
          for (final r in examRows)
            {
              'date': (r as Map)['exam_date'].toString(),
              'session': (r['session'] as num).toInt(),
              'courseName': r['course_name'].toString(),
            },
        ];
        _applyExamsList(mapped);
        _examsStatus = (examRows.first as Map)['status']?.toString() ?? 'published';
        await prefs.setString(_examsKey, jsonEncode(mapped));
        await prefs.setString(_examsStatusKey, _examsStatus);
      }
    } catch (error, stack) {
      AppLogger.warning('adminOverrides.syncExamsTable', error, stack);
    }
    try {
      final rows = await SupabaseConfig.client!
          .from('college_settings')
          .select('key, value')
          .inFilter('key', [_examsKey, _coursesKey, _planKey]);
      for (final row in rows) {
        final key = row['key']?.toString();
        final value = row['value'];
        if (key == _examsKey && value is List) {
          _applyExamsList(value);
          await prefs.setString(_examsKey, jsonEncode(value));
        } else if (key == _coursesKey && value is Map) {
          _applyCoursesMap(jsonEncode(value));
          await prefs.setString(_coursesKey, jsonEncode(value));
        } else if (key == _planKey && value is Map) {
          _applyPlanMap(jsonEncode(value));
          await prefs.setString(_planKey, jsonEncode(value));
        }
      }
      revision.value++;
    } catch (error, stack) {
      AppLogger.warning('adminOverrides.syncFromServer', error, stack);
    }
  }

  static void _applyExamsList(List<dynamic> list) {
    _examsOverride = [
      for (final e in list)
        OfficialExam(
          date: DateTime.parse((e as Map)['date'] as String),
          session: (e['session'] as num).toInt(),
          courseName: e['courseName'] as String,
        ),
    ];
  }

  static void _applyCoursesMap(String rawJson) {
    _courseOverrides = {
      for (final entry in (jsonDecode(rawJson) as Map<String, dynamic>).entries)
        entry.key: Map<String, dynamic>.from(entry.value as Map),
    };
  }

  static void _applyPlanMap(String rawJson) {
    _planOverrides = {
      for (final entry in (jsonDecode(rawJson) as Map<String, dynamic>).entries)
        entry.key: [for (final c in entry.value as List) c.toString()],
    };
  }

  static Future<void> _pushSetting(String key, Object value) async {
    if (!_hasLiveSupabase) return;
    try {
      await SupabaseConfig.client!.from('college_settings').upsert({
        'key': key,
        'value': value,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (error, stack) {
      AppLogger.warning('adminOverrides.pushSetting', error, stack);
    }
  }

  static Future<void> _deleteSetting(String key) async {
    if (!_hasLiveSupabase) return;
    try {
      await SupabaseConfig.client!
          .from('college_settings')
          .delete()
          .eq('key', key);
    } catch (error, stack) {
      AppLogger.warning('adminOverrides.deleteSetting', error, stack);
    }
  }

  // ---- Exams -------------------------------------------------------------

  static List<OfficialExam> effectiveExamsForRole(String role) {
    if (_examsStatus != 'published' && role.trim().toLowerCase() != 'admin') {
      return OfficialExamSchedule.exams;
    }
    return _examsOverride ?? OfficialExamSchedule.exams;
  }

  static List<OfficialExam> get effectiveExams =>
      effectiveExamsForRole(SupabaseConfig.role);

  static Future<void> saveExams(
    List<OfficialExam> exams, {
    String status = 'published',
  }) async {
    final sorted = [...exams]
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.session.compareTo(b.session);
      });
    _examsOverride = sorted;
    _examsStatus = status;
    final payload = [
      for (final e in sorted)
        {
          'date': e.date.toIso8601String(),
          'session': e.session,
          'courseName': e.courseName,
        },
    ];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_examsKey, jsonEncode(payload));
    await prefs.setString(_examsStatusKey, status);
    await _pushSetting(_examsKey, payload);
    if (_hasLiveSupabase) {
      try {
        final client = SupabaseConfig.client!;
        await client.from('official_exam_schedules').delete().neq('id', '');
        await client.from('official_exam_schedules').insert([
          for (var i = 0; i < sorted.length; i++)
            {
              'id': 'exam_${(i + 1).toString().padLeft(2, '0')}',
              'course_name': sorted[i].courseName,
              'exam_date': sorted[i].date.toIso8601String().split('T').first,
              'session': sorted[i].session,
              'status': status,
            },
        ]);
      } catch (error, stack) {
        AppLogger.warning('adminOverrides.pushExamsTable', error, stack);
      }
    }
    revision.value++;
  }

  static Future<void> resetExams() async {
    _examsOverride = null;
    _examsStatus = 'published';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_examsKey);
    await prefs.remove(_examsStatusKey);
    await _deleteSetting(_examsKey);
    revision.value++;
  }

  // ---- Plan courses ------------------------------------------------------

  static AcademicCourse? applyCourseOverride(AcademicCourse course) {
    final o = _courseOverrides[course.code];
    if (o == null) return course;
    if (o['deleted'] == true) return null;
    return AcademicCourse(
      code: course.code,
      nameEn: (o['nameEn'] as String?) ?? course.nameEn,
      nameAr: (o['nameAr'] as String?) ?? course.nameAr,
      credits: (o['credits'] as int?) ?? course.credits,
      category: (o['category'] as String?) ?? course.category,
      department: (o['department'] as String?) ?? course.department,
      isMandatory: course.isMandatory,
      prerequisites: course.prerequisites,
      lectureHours: course.lectureHours,
      exerciseHours: course.exerciseHours,
      labHours: course.labHours,
      minEarnedCredits: course.minEarnedCredits,
    );
  }

  static List<AcademicCourse> get addedCourses => [
    for (final entry in _courseOverrides.entries)
      if (entry.value['added'] == true && entry.value['deleted'] != true)
        AcademicCourse(
          code: entry.key,
          nameEn: entry.value['nameEn'] as String? ?? entry.key,
          nameAr: entry.value['nameAr'] as String? ?? entry.key,
          credits: entry.value['credits'] as int? ?? 3,
          category: entry.value['category'] as String? ?? 'Major',
          department: entry.value['department'] as String? ?? 'College',
        ),
  ];

  static Future<void> saveCourse({
    required String code,
    required String nameEn,
    required String nameAr,
    required int credits,
    required String category,
    required String department,
    required bool isNew,
  }) async {
    _courseOverrides[code] = {
      'nameEn': nameEn,
      'nameAr': nameAr,
      'credits': credits,
      'category': category,
      'department': department,
      if (isNew) 'added': true,
    };
    await _persistCourses();
  }

  static Future<void> deleteCourse(String code) async {
    final existing = _courseOverrides[code];
    _courseOverrides[code] = {...?existing, 'deleted': true};
    await _persistCourses();
  }

  static Future<void> _persistCourses() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_coursesKey, jsonEncode(_courseOverrides));
    await _pushSetting(_coursesKey, _courseOverrides);
    revision.value++;
  }

  // ---- Semester plan assignment ------------------------------------------

  static String planKey(String major, int year, int semester) =>
      '$major|$year|$semester';

  static List<String>? planOverrideCodes(
    String major,
    int year,
    int semester,
  ) => _planOverrides[planKey(major, year, semester)];

  static Future<void> savePlanCodes(
    String major,
    int year,
    int semester,
    List<String> codes,
  ) async {
    _planOverrides[planKey(major, year, semester)] = codes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_planKey, jsonEncode(_planOverrides));
    await _pushSetting(_planKey, _planOverrides);
    revision.value++;
  }

  static Future<void> resetPlansAndCourses() async {
    _courseOverrides = {};
    _planOverrides = {};
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_coursesKey);
    await prefs.remove(_planKey);
    await _deleteSetting(_coursesKey);
    await _deleteSetting(_planKey);
    revision.value++;
  }
}
