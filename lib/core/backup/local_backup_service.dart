import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local backup/restore for on-device Academix data.
///
/// Only an allowlist of academic data keys is exported/restored. Roles,
/// sign-in/session data and any credential-like keys are never included.
class LocalBackupService {
  const LocalBackupService();

  static const int formatVersion = 1;

  static const Set<String> _exactKeys = {
    'real_registered_students_db',
    'official_semester_timetable_db',
    'timetable_publish_meta_db',
    'academic_calendar_dates_db',
    'course_sections_status_db',
    'registration_audit_events_db',
    'academic_petitions_db',
    'academic_notifications_db',
    'saved_academic_profile',
  };

  static const List<String> _prefixes = [
    'advisor_note_to_',
    'student_assessments_',
    'student_warnings_',
    'student_attendance_',
    'saved_academic_profile_',
  ];

  static bool isAllowedKey(String key) =>
      _exactKeys.contains(key) || _prefixes.any(key.startsWith);

  Future<String> exportJson() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, String>{};
    for (final key in prefs.getKeys()) {
      if (!isAllowedKey(key)) continue;
      final value = prefs.getString(key);
      if (value != null) data[key] = value;
    }
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'academix',
      'formatVersion': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': data,
    });
  }

  /// Validates a backup without writing anything; returns its key count.
  int previewKeyCount(String source) => _decode(source).length;

  Future<int> restoreJson(String source) async {
    final data = _decode(source);
    final prefs = await SharedPreferences.getInstance();
    for (final entry in data.entries) {
      final ok = await prefs.setString(entry.key, entry.value);
      if (!ok) {
        throw StateError('Could not restore ${entry.key} on this device.');
      }
    }
    return data.length;
  }

  Map<String, String> _decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Backup file is not a JSON object.');
    }
    if (decoded['app'] != 'academix' ||
        decoded['formatVersion'] != formatVersion) {
      throw const FormatException('Unsupported Academix backup format.');
    }
    final rawData = decoded['data'];
    if (rawData is! Map) {
      throw const FormatException('Backup file has no data object.');
    }
    final data = <String, String>{};
    for (final entry in rawData.entries) {
      final key = entry.key.toString();
      if (!isAllowedKey(key)) {
        throw FormatException('Backup contains a disallowed key: $key');
      }
      if (entry.value is! String) {
        throw FormatException('Backup value for $key is not text.');
      }
      data[key] = entry.value as String;
    }
    if (data.isEmpty) {
      throw const FormatException('Backup file contains no data.');
    }
    return data;
  }
}
