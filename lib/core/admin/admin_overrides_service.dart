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
  static const String _coursesKey = 'admin_course_overrides_v1';
  static const String _planKey = 'admin_plan_overrides_v1';

  /// Bumped after every save so open views can rebuild.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static List<OfficialExam>? _examsOverride;
  static Map<String, Map<String, dynamic>> _courseOverrides = {};
  static Map<String, List<String>> _planOverrides = {};
  static bool _loaded = false;

  static bool get isLoaded => _loaded;
  static bool get hasExamOverride => _examsOverride != null;

  static bool get _hasLiveSupabase =>
      !SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final examsJson = prefs.getString(_examsKey);
    if (examsJson != null) {
      _applyExamsList(jsonDecode(examsJson) as List);
    }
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
    try {
      final rows = await SupabaseConfig.client!
          .from('college_settings')
          .select('key, value')
          .inFilter('key', [_examsKey, _coursesKey, _planKey]);
      final prefs = await SharedPreferences.getInstance();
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

  static List<OfficialExam> get effectiveExams =>
      _examsOverride ?? OfficialExamSchedule.exams;

  static Future<void> saveExams(List<OfficialExam> exams) async {
    final sorted = [...exams]
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.session.compareTo(b.session);
      });
    _examsOverride = sorted;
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
    await _pushSetting(_examsKey, payload);
    revision.value++;
  }

  static Future<void> resetExams() async {
    _examsOverride = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_examsKey);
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
