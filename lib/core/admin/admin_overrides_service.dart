import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/onboarding/data/models/academic_course.dart';
import '../../features/timetable/data/official_exam_schedule.dart';

/// Local, Admin-only edits to major study plans and the exam schedule.
///
/// The bundled catalog / official exam PDF stay the defaults. When an Admin
/// edits a plan course or an exam, the edited version is stored locally in
/// SharedPreferences and every view that reads through this service (catalog
/// lookups, semester plan, exam schedule modal) shows the Admin version.
/// Clearing the overrides restores the bundled/official data.
///
/// Note: this is local storage on the Admin's device, like the rest of the
/// app's local workflows; it is not server-enforced yet.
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

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final examsJson = prefs.getString(_examsKey);
    if (examsJson != null) {
      _examsOverride = [
        for (final e in jsonDecode(examsJson) as List)
          OfficialExam(
            date: DateTime.parse((e as Map)['date'] as String),
            session: e['session'] as int,
            courseName: e['courseName'] as String,
          ),
      ];
    }
    final coursesJson = prefs.getString(_coursesKey);
    if (coursesJson != null) {
      _courseOverrides = {
        for (final entry
            in (jsonDecode(coursesJson) as Map<String, dynamic>).entries)
          entry.key: Map<String, dynamic>.from(entry.value as Map),
      };
    }
    final planJson = prefs.getString(_planKey);
    if (planJson != null) {
      _planOverrides = {
        for (final entry
            in (jsonDecode(planJson) as Map<String, dynamic>).entries)
          entry.key: [for (final c in entry.value as List) c as String],
      };
    }
    _loaded = true;
    revision.value++;
  }

  // ---- Exams -------------------------------------------------------------

  /// Admin-edited exams if present, otherwise the official schedule.
  static List<OfficialExam> get effectiveExams =>
      _examsOverride ?? OfficialExamSchedule.exams;

  static Future<void> saveExams(List<OfficialExam> exams) async {
    final sorted = [...exams]
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.session.compareTo(b.session);
      });
    _examsOverride = sorted;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _examsKey,
      jsonEncode([
        for (final e in sorted)
          {
            'date': e.date.toIso8601String(),
            'session': e.session,
            'courseName': e.courseName,
          },
      ]),
    );
    revision.value++;
  }

  static Future<void> resetExams() async {
    _examsOverride = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_examsKey);
    revision.value++;
  }

  // ---- Plan courses ------------------------------------------------------

  /// Applies any Admin edit (name/credits/department, or deletion) to a
  /// bundled course. Returns null when the Admin deleted the course.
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

  /// Courses the Admin added that are not in the bundled catalog.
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
    revision.value++;
  }

  // ---- Semester plan assignment ------------------------------------------

  static String planKey(String major, int year, int semester) =>
      '$major|$year|$semester';

  /// Admin-edited course codes for a major semester, or null if untouched.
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
    revision.value++;
  }

  static Future<void> resetPlansAndCourses() async {
    _courseOverrides = {};
    _planOverrides = {};
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_coursesKey);
    await prefs.remove(_planKey);
    revision.value++;
  }
}
