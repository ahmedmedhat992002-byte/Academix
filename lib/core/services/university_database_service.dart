import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../audit/audit_log_service.dart';
import '../config/supabase_config.dart';
import '../import/csv_import.dart';
import '../logging/app_logger.dart';
import '../models/timetable_slot.dart';
import '../registration/registration_policy.dart';
import 'notifications_service.dart';
import 'shared_demo.dart';

class UniversityDatabaseService {
  static const String _kStudentsKey = 'real_registered_students_db';
  static const String _kUserRolePrefix = 'user_role_';
  static const String _kAdvisorNotesPrefix = 'advisor_note_to_';
  static const String _kAssessmentsPrefix = 'student_assessments_';
  static const String _kWarningsPrefix = 'student_warnings_';
  static const String _kAttendancePrefix = 'student_attendance_';
  static const String _kOfficialSemesterTimetableKey =
      'official_semester_timetable_db';
  static const String _kTimetablePublishMetaKey = 'timetable_publish_meta_db';
  static const String _kAcademicCalendarDatesKey = 'academic_calendar_dates_db';
  static const String _kCourseSectionsKey = 'course_sections_status_db';
  static const String _kRegistrationAuditKey = 'registration_audit_events_db';

  /// Canonical registration status value (draft / pending_adviser /
  /// revision_requested / approved / admin_registered). Legacy labels such
  /// as 'Pending Approval' or 'Approved ✅' are normalised on read/write.
  static String canonicalRegistrationStatus(Object? value) =>
      RegistrationPolicy.statusValue(RegistrationPolicy.statusFromText(value));

  static RegistrationStatus _statusOf(Map<String, dynamic> student) =>
      RegistrationPolicy.statusFromText(
        student['status'] ?? student['registrationStatus'],
      );

  static int _yearOf(Map<String, dynamic> student) =>
      RegistrationPolicy.yearLevelFromText(
        student['level'] ?? student['academicYear'] ?? student['year'],
      );

  /// Status for a record that may predate canonical statuses: a year-2+
  /// student with submitted courses is awaiting the Adviser; a first-year
  /// (or courseless) record is still a draft until Admin registers it.
  static String _derivedStatus(Map<String, dynamic> student) {
    final raw = student['status'] ?? student['registrationStatus'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return canonicalRegistrationStatus(raw);
    }
    final courses = student['courses'];
    final hasCourses = courses is List && courses.isNotEmpty;
    return _yearOf(student) >= 2 && hasCourses
        ? RegistrationPolicy.statusValue(RegistrationStatus.pendingAdviser)
        : RegistrationPolicy.statusValue(RegistrationStatus.draft);
  }

  Future<void> _appendRegistrationAudit(Map<String, dynamic> event) =>
      AuditLogService.instance.append(event);

  /// Local audit trail for Admin/Adviser decisions (demo/local mode;
  /// server-side enforcement remains blocked with the backend phase).
  Future<List<Map<String, dynamic>>> getRegistrationAuditEvents() =>
      AuditLogService.instance.readAll();

  /// Apply an Admin registration change to the local student record, keep
  /// a same-device saved profile in sync, and append an audit event.
  Future<void> _applyAdminRegistrationLocally({
    required Map<String, dynamic> student,
    required List<String> courseCodes,
    required RegistrationStatus newStatus,
    required Map<String, dynamic> auditEvent,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final students = _getLocalStudents(prefs);
    final id = student['id']?.toString();
    final owner = student['owner']?.toString();
    final index = students.indexWhere(
      (s) =>
          (id != null && s['id']?.toString() == id) ||
          (owner != null && s['owner']?.toString() == owner),
    );
    final record = <String, dynamic>{
      if (index >= 0) ...students[index] else ...student,
      'courses': courseCodes,
      'status': RegistrationPolicy.statusValue(newStatus),
      'updatedAt': DateTime.now().toIso8601String(),
    };
    if (index >= 0) {
      students[index] = record;
    } else {
      students.add(record);
    }
    await prefs.setString(_kStudentsKey, jsonEncode(students));

    // Same-device demo: reflect the Admin registration in the saved
    // student profile so the student sees it as locked/view-only.
    try {
      // Profiles are stored per account: saved_academic_profile_<uid>.
      for (final key in prefs.getKeys().where(
        (k) => k.startsWith('saved_academic_profile'),
      )) {
        final saved = prefs.getString(key);
        if (saved == null) continue;
        final profile = Map<String, dynamic>.from(jsonDecode(saved) as Map);
        if (id != null && profile['studentId']?.toString() == id) {
          profile['currentTermCourseCodes'] = courseCodes;
          profile['hasCompletedSetup'] = true;
          profile['registrationStatus'] = RegistrationPolicy.statusValue(
            newStatus,
          );
          await prefs.setString(key, jsonEncode(profile));
        }
      }
    } catch (error, stack) {
      AppLogger.warning('adminRegistration.profileSync', error, stack);
    }

    await _appendRegistrationAudit(auditEvent);
  }

  /// Admin registers a first-year student's term courses. The record
  /// becomes admin_registered (final/view-only for student and Adviser).
  Future<bool> _isLocalStudent(Map<String, dynamic> student) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = student['id']?.toString();
      final owner = student['owner']?.toString();
      return _getLocalStudents(prefs).any(
        (s) =>
            (id != null && s['id']?.toString() == id) ||
            (owner != null && s['owner']?.toString() == owner),
      );
    } catch (_) {
      return false;
    }
  }

  /// Try to persist an Admin registration on the server. Returns true
  /// when the student's server record was actually updated.
  Future<bool> _syncAdminRegistrationToServer({
    required Map<String, dynamic> student,
    required List<String> courseCodes,
    required RegistrationStatus newStatus,
    String? reason,
  }) async {
    if (SupabaseConfig.demo || SupabaseConfig.client == null) return false;
    final client = SupabaseConfig.client!;
    final owner = student['owner']?.toString();
    // Preferred: security-definer RPC (see supabase migration).
    try {
      await client.rpc(
        newStatus == RegistrationStatus.adminRegistered && reason == null
            ? 'admin_register_first_year'
            : 'admin_override_registration',
        params: {
          'student': owner ?? student['id'],
          'courses': courseCodes,
          'reason': ?reason,
        },
      );
      return true;
    } catch (error, stack) {
      AppLogger.warning('adminRegistration.rpc', error, stack);
    }
    // Fallback: direct update (works once staff RLS policies exist).
    if (owner == null || owner.isEmpty) return false;
    try {
      final updated = await client
          .from('student_records')
          .update({'courses': courseCodes})
          .eq('owner', owner)
          .select('owner');
      if (updated.isEmpty) return false;
      await client.from('student_reviews').upsert({
        'owner': owner,
        'status': RegistrationPolicy.statusValue(newStatus),
      }, defaultToNull: false);
      return true;
    } catch (error, stack) {
      AppLogger.warning('adminRegistration.directUpdate', error, stack);
      return false;
    }
  }

  Future<void> adminRegisterFirstYear({
    required Map<String, dynamic> student,
    required List<String> courseCodes,
  }) async {
    throw StateError(
      'First-year course registration is handled by the Academic Advisor.',
    );
  }

  /// Advisor registers a first-year student's term courses. Approved
  /// immediately (no pending state).
  Future<void> advisorRegisterFirstYear({
    required Map<String, dynamic> student,
    required List<String> courseCodes,
  }) async {
    if (_yearOf(student) > 1) {
      throw StateError(
        'Advisor direct registration is only for first-year students.',
      );
    }
    if (courseCodes.isEmpty) {
      throw const FormatException('Select at least one course.');
    }
    final previous = _statusOf(student);
    final owner = student['owner']?.toString();
    var synced = false;
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      final client = SupabaseConfig.client!;
      try {
        await client.rpc(
          'advisor_register_first_year',
          params: {'student': owner ?? student['id'], 'courses': courseCodes},
        );
        synced = true;
      } catch (error, stack) {
        AppLogger.warning('advisorRegisterFirstYear.rpc', error, stack);
        if (owner != null && owner.isNotEmpty) {
          try {
            final updated = await client
                .from('student_records')
                .update({'courses': courseCodes})
                .eq('owner', owner)
                .select('owner');
            if (updated.isNotEmpty) {
              await client.from('student_reviews').upsert({
                'owner': owner,
                'status': 'approved',
              }, defaultToNull: false);
              synced = true;
            }
          } catch (e2, s2) {
            AppLogger.warning('advisorRegisterFirstYear.fallback', e2, s2);
          }
        }
      }
      if (synced && owner != null && owner.contains('-')) {
        try {
          await NotificationsService.instance.addNotification(
            AcademicNotification(
              id: 'adv_y1_${DateTime.now().millisecondsSinceEpoch}',
              titleAr: 'تم تسجيل مقررات الفرقة الأولى ✅',
              titleEn: 'First-Year Courses Registered ✅',
              messageAr:
                  'قام المرشد الأكاديمي بتسجيل واعتماد مقرراتك لهذا الفصل.',
              messageEn:
                  'Your academic advisor registered and approved your courses for this term.',
              timestamp: DateTime.now(),
              type: NotificationType.approval,
            ),
            recipientOwner: owner,
          );
        } catch (_) {}
      }
    }
    if (!synced && !await _isLocalStudent(student)) {
      throw StateError(
        'Could not save first-year registration on the server.',
      );
    }
    final decisions = <String, Map<String, dynamic>>{
      for (final c in courseCodes) c: {'status': 'approved'},
    };
    await _applyRegistrationLocally(
      student: student,
      courseCodes: courseCodes,
      newStatus: RegistrationStatus.approved,
      courseDecisions: decisions,
      auditEvent: {
        'kind': 'advisor_register_first_year',
        'actor_role': 'adviser',
        'student_id': student['id'],
        'owner': student['owner'],
        'courses': courseCodes,
        'previous_status': RegistrationPolicy.statusValue(previous),
        'new_status': 'approved',
      },
    );
  }

  /// Advisor approves or rejects a Year 2+ student's registration (per course
  /// when [courseCode] is provided, or bulk for all submitted courses).
  Future<Map<String, dynamic>> advisorDecideRegistration({
    required Map<String, dynamic> student,
    required String decision,
    String? courseCode,
    String? reason,
  }) async {
    final cleanDecision = decision.trim().toLowerCase();
    if (cleanDecision != 'approved' && cleanDecision != 'rejected') {
      throw ArgumentError('Decision must be approved or rejected.');
    }
    final year = _yearOf(student);
    final currentStatus = _statusOf(student);
    RegistrationPolicy.validateAdviserDecision(
      studentYear: year,
      status: currentStatus,
      approve: cleanDecision == 'approved',
      revisionReason: reason,
    );
    final cleanReason = reason?.trim().isNotEmpty == true ? reason!.trim() : null;
    final courses = List<String>.from(student['courses'] ?? const []);
    final decisions = <String, Map<String, dynamic>>{};
    final existingDecisions = student['course_decisions'];
    if (existingDecisions is Map) {
      for (final entry in existingDecisions.entries) {
        if (entry.value is Map) {
          decisions[entry.key.toString()] = Map<String, dynamic>.from(
            entry.value as Map,
          );
        }
      }
    }
    if (courseCode != null && courseCode.isNotEmpty) {
      decisions[courseCode] = {
        'status': cleanDecision,
        if (cleanDecision == 'rejected' && cleanReason != null)
          'reason': cleanReason,
      };
    } else {
      for (final c in courses) {
        decisions[c] = {
          'status': cleanDecision,
          if (cleanDecision == 'rejected' && cleanReason != null)
            'reason': cleanReason,
        };
      }
    }

    var anyPending = false;
    var anyApproved = false;
    for (final c in courses) {
      final s = decisions[c]?['status']?.toString() ?? 'pending_adviser';
      if (s == 'pending_adviser') anyPending = true;
      if (s == 'approved') anyApproved = true;
    }
    final overallStatus = anyPending
        ? RegistrationStatus.pendingAdviser
        : (anyApproved
              ? RegistrationStatus.approved
              : RegistrationStatus.rejected);
    final overallStatusStr = RegistrationPolicy.statusValue(overallStatus);

    final owner = student['owner']?.toString();
    var synced = false;
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      final client = SupabaseConfig.client!;
      try {
        await client.rpc(
          'advisor_decide_registration',
          params: {
            'student': owner ?? student['id'],
            'decision': cleanDecision,
            'reason': ?cleanReason,
            if (courseCode != null && courseCode.isNotEmpty)
              'course_code': courseCode,
          },
        );
        synced = true;
      } catch (error, stack) {
        AppLogger.warning('advisorDecideRegistration.rpc', error, stack);
        if (owner != null && owner.isNotEmpty) {
          try {
            await client.from('student_reviews').upsert({
              'owner': owner,
              'status': overallStatusStr,
              'revision_reason': ?cleanReason,
              'revision_course': ?courseCode,
            }, defaultToNull: false);
            synced = true;
          } catch (e2, s2) {
            AppLogger.warning('advisorDecideRegistration.fallback', e2, s2);
          }
        }
      }
      if (synced && owner != null && owner.contains('-')) {
        try {
          await NotificationsService.instance.addNotification(
            AcademicNotification(
              id: 'dec_${DateTime.now().millisecondsSinceEpoch}',
              titleAr: cleanDecision == 'approved'
                  ? 'تم اعتماد تسجيل المقرر ✅'
                  : 'تم رفض تسجيل المقرر ❌',
              titleEn: cleanDecision == 'approved'
                  ? 'Course Registration Approved ✅'
                  : 'Course Registration Rejected ❌',
              messageAr: courseCode != null
                  ? 'المقرر $courseCode: ${cleanDecision == 'approved' ? 'تمت الموافقة' : 'مرفوض'}${cleanReason != null ? ' — $cleanReason' : ''}'
                  : (cleanDecision == 'approved'
                        ? 'تمت الموافقة على تسجيل موادك لهذا الفصل.'
                        : 'تم رفض تسجيل موادك${cleanReason != null ? ': $cleanReason' : ''}'),
              messageEn: courseCode != null
                  ? 'Course $courseCode: ${cleanDecision == 'approved' ? 'Approved' : 'Rejected'}${cleanReason != null ? ' — $cleanReason' : ''}'
                  : (cleanDecision == 'approved'
                        ? 'Your course registration has been approved.'
                        : 'Your course registration was rejected${cleanReason != null ? ': $cleanReason' : ''}'),
              timestamp: DateTime.now(),
              type: cleanDecision == 'approved'
                  ? NotificationType.approval
                  : NotificationType.warning,
            ),
            recipientOwner: owner,
          );
        } catch (_) {}
      }
    }

    if (!synced && !await _isLocalStudent(student)) {
      throw StateError('Could not save advisor decision on the server.');
    }

    await _applyRegistrationLocally(
      student: student,
      courseCodes: courses,
      newStatus: overallStatus,
      courseDecisions: decisions,
      rejectionReason: cleanReason,
      auditEvent: {
        'kind': courseCode != null
            ? 'advisor_${cleanDecision}_course'
            : 'advisor_${cleanDecision}_registration',
        'actor_role': 'adviser',
        'student_id': student['id'],
        'owner': student['owner'],
        'course': ?courseCode,
        'reason': ?cleanReason,
        'previous_status': RegistrationPolicy.statusValue(currentStatus),
        'new_status': overallStatusStr,
      },
    );

    return {
      'status': overallStatusStr,
      'course_decisions': decisions,
      'rejection_reason': ?cleanReason,
    };
  }

  Future<void> _applyRegistrationLocally({
    required Map<String, dynamic> student,
    required List<String> courseCodes,
    required RegistrationStatus newStatus,
    Map<String, Map<String, dynamic>>? courseDecisions,
    String? rejectionReason,
    required Map<String, dynamic> auditEvent,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final students = _getLocalStudents(prefs);
    final id = student['id']?.toString();
    final owner = student['owner']?.toString();
    final index = students.indexWhere(
      (s) =>
          (id != null && s['id']?.toString() == id) ||
          (owner != null && s['owner']?.toString() == owner),
    );
    final record = <String, dynamic>{
      if (index >= 0) ...students[index] else ...student,
      'courses': courseCodes,
      'status': RegistrationPolicy.statusValue(newStatus),
      'course_decisions': ?courseDecisions,
      'rejection_reason': ?rejectionReason,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    if (index >= 0) {
      students[index] = record;
    } else {
      students.add(record);
    }
    await prefs.setString(_kStudentsKey, jsonEncode(students));

    try {
      for (final key in prefs.getKeys().where(
        (k) => k.startsWith('saved_academic_profile'),
      )) {
        final saved = prefs.getString(key);
        if (saved == null) continue;
        final profile = Map<String, dynamic>.from(jsonDecode(saved) as Map);
        if (id != null && profile['studentId']?.toString() == id) {
          profile['currentTermCourseCodes'] = courseCodes;
          profile['hasCompletedSetup'] = true;
          profile['registrationStatus'] = RegistrationPolicy.statusValue(
            newStatus,
          );
          if (courseDecisions != null) {
            profile['courseDecisions'] = courseDecisions;
          }
          if (rejectionReason != null) {
            profile['rejectionReason'] = rejectionReason;
          }
          await prefs.setString(key, jsonEncode(profile));
        }
      }
    } catch (error, stack) {
      AppLogger.warning('registration.profileSync', error, stack);
    }

    await _appendRegistrationAudit(auditEvent);
  }

  /// Documented Admin override of a locked (approved/admin-registered)
  /// registration. A reason is required and recorded in the audit trail;
  /// the record stays locked afterwards.
  Future<void> adminOverrideRegistration({
    required Map<String, dynamic> student,
    required List<String> courseCodes,
    required String reason,
  }) async {
    final previous = _statusOf(student);
    RegistrationPolicy.validateAdminOverride(status: previous, reason: reason);
    if (courseCodes.isEmpty) {
      throw const FormatException('Select at least one course.');
    }
    final newStatus = _yearOf(student) <= 1
        ? RegistrationStatus.adminRegistered
        : RegistrationStatus.approved;
    final synced = await _syncAdminRegistrationToServer(
      student: student,
      courseCodes: courseCodes,
      newStatus: newStatus,
      reason: reason.trim(),
    );
    if (!synced && !await _isLocalStudent(student)) {
      throw StateError(
        'Could not save the override on the server. '
        'Staff server access is not enabled yet.',
      );
    }
    await _applyAdminRegistrationLocally(
      student: student,
      courseCodes: courseCodes,
      newStatus: newStatus,
      auditEvent: {
        'kind': 'admin_override_registration',
        'actor_role': 'admin',
        'student_id': student['id'],
        'owner': student['owner'],
        'courses': courseCodes,
        'reason': reason.trim(),
        'previous_status': RegistrationPolicy.statusValue(previous),
        'new_status': RegistrationPolicy.statusValue(newStatus),
      },
    );
  }

  /// Admin assigns (or clears, with an empty name) a student's Adviser.
  Future<void> assignAdviser({
    required Map<String, dynamic> student,
    required String adviserName,
    String? adviserOwner,
  }) async {
    final id = student['id']?.toString();
    final owner = student['owner']?.toString();
    if (!SupabaseConfig.demo &&
        SupabaseConfig.client?.auth.currentUser != null &&
        owner != null &&
        owner.contains('-')) {
      await SupabaseConfig.client!.rpc(
        'admin_assign_adviser',
        params: {
          'p_student': owner,
          'p_advisor': adviserOwner,
          'p_advisor_name': adviserName.trim(),
        },
      );
      if (adviserName.trim().isNotEmpty) {
        try {
          await NotificationsService.instance.addNotification(
            AcademicNotification(
              id: 'adv_${DateTime.now().millisecondsSinceEpoch}',
              titleAr: 'تم تعيين مرشدك الأكاديمي 👨‍🏫',
              titleEn: 'Academic Advisor Assigned 👨‍🏫',
              messageAr: 'تم تعيين (${adviserName.trim()}) مرشداً أكاديمياً لك.',
              messageEn: '${adviserName.trim()} has been assigned as your academic advisor.',
              timestamp: DateTime.now(),
              type: NotificationType.general,
            ),
            recipientOwner: owner,
          );
        } catch (_) {}
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final students = _getLocalStudents(prefs);
    final index = students.indexWhere(
      (s) =>
          (id != null && s['id']?.toString() == id) ||
          (owner != null && s['owner']?.toString() == owner),
    );
    final previous = index >= 0
        ? (students[index]['advisor'] ?? '').toString()
        : (student['advisor'] ?? '').toString();
    final record = <String, dynamic>{
      if (index >= 0) ...students[index] else ...student,
      'advisor': adviserName.trim(),
      'updatedAt': DateTime.now().toIso8601String(),
    };
    if (index >= 0) {
      students[index] = record;
    } else {
      students.add(record);
    }
    final ok = await prefs.setString(_kStudentsKey, jsonEncode(students));
    if (!ok) {
      throw StateError('Could not save the Adviser assignment on this device.');
    }
    await _appendRegistrationAudit({
      'kind': 'admin_assign_adviser',
      'actor_role': 'admin',
      'student_id': id,
      'owner': owner,
      'details':
          'Adviser: ${previous.isEmpty ? '(none)' : previous} -> '
          '${adviserName.trim().isEmpty ? '(none)' : adviserName.trim()}',
    });
  }

  /// List registered Advisors from Supabase for Admin assignment pickers.
  Future<List<Map<String, dynamic>>> getAvailableAdvisors() async {
    if (SupabaseConfig.demo || SupabaseConfig.client?.auth.currentUser == null) {
      return const [];
    }
    try {
      final rows = await SupabaseConfig.client!.rpc('list_advisors');
      return (rows as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (error, stack) {
      AppLogger.warning('admin.listAdvisors', error, stack);
      return const [];
    }
  }

  /// Persist previewed attendance CSV rows (Supabase + local cache).
  Future<int> importAttendance(List<AttendanceImportRow> rows) async {
    if (rows.isEmpty) return 0;
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      final client = SupabaseConfig.client!;
      for (final row in rows) {
        await client.rpc(
          'admin_upsert_course_attendance',
          params: {
            'p_student_id': row.studentId,
            'p_course': row.courseCode,
            'p_held': row.held,
            'p_attended': row.attended,
            'p_warning_at_absences': row.warningAtAbsences,
          },
        );
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final byStudent = <String, List<AttendanceImportRow>>{};
    for (final row in rows) {
      (byStudent[row.studentId] ??= []).add(row);
    }
    for (final entry in byStudent.entries) {
      final key = '$_kAttendancePrefix${entry.key}';
      final existing = <String, Map<String, dynamic>>{};
      final raw = prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        for (final item in jsonDecode(raw) as List) {
          final map = Map<String, dynamic>.from(item as Map);
          existing[map['course'].toString()] = map;
        }
      }
      for (final row in entry.value) {
        existing[row.courseCode] = row.toJson();
      }
      final ok = await prefs.setString(
        key,
        jsonEncode(existing.values.toList()),
      );
      if (!ok) {
        throw StateError('Could not save imported attendance on this device.');
      }
    }
    await _appendRegistrationAudit({
      'kind': 'admin_import_attendance_csv',
      'actor_role': 'admin',
      'details':
          '${rows.length} attendance row(s) for '
          '${byStudent.length} student(s)',
    });
    return rows.length;
  }

  static final ValueNotifier<DateTime> timetableUpdateNotifier =
      ValueNotifier<DateTime>(DateTime.now());
  static final ValueNotifier<DateTime> calendarUpdateNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  UniversityDatabaseService._();
  static final UniversityDatabaseService instance =
      UniversityDatabaseService._();

  /// Save or update user role (Student, Advisor, Admin)
  Future<void> saveUserRole(String email, String role) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(
      '$_kUserRolePrefix${email.trim().toLowerCase()}',
      role,
    );
    if (!ok) throw StateError('Could not save the user role on this device.');
  }

  /// Get role assigned to an email (defaults to 'Student')
  Future<String> getUserRole(String email) async {
    try {
      if (!SupabaseConfig.demo &&
          SupabaseConfig.client?.auth.currentUser != null) {
        return SupabaseConfig.role;
      }
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(
            '$_kUserRolePrefix${email.trim().toLowerCase()}',
          ) ??
          'Student';
    } catch (error, stack) {
      AppLogger.warning('userRole.load', error, stack);
      return 'Student';
    }
  }

  Future<List<Map<String, dynamic>>> _scopedPages(
    Set<String>? owners,
    Future<List<Map<String, dynamic>>> Function(
      List<String>? group,
      int start,
      int end,
    )
    fetch,
  ) async {
    const pageSize = 200;
    final ids = owners?.toList();
    final results = <Map<String, dynamic>>[];
    for (var offset = 0; offset < (ids?.length ?? 1); offset += 50) {
      final group = ids?.skip(offset).take(50).toList();
      for (var start = 0; ; start += pageSize) {
        final page = await fetch(group, start, start + pageSize - 1);
        results.addAll(page);
        if (page.length < pageSize) break;
      }
    }
    return results;
  }

  /// Get all real enrolled students (Live Supabase + local storage fallback)
  Future<List<Map<String, dynamic>>> getAllStudents({
    Set<String>? owners,
  }) async {
    if (SharedDemo.enabled) {
      return List<Map<String, dynamic>>.from(
        await SharedDemo.request('students'),
      );
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final client = SupabaseConfig.client!;
        if (client.auth.currentUser != null) {
          final rows = await _scopedPages(owners, (group, start, end) {
            var query = client
                .from('student_records')
                .select('*,student_reviews(*)');
            if (group != null) query = query.inFilter('owner', group);
            return query.order('owner').range(start, end);
          }).timeout(const Duration(seconds: 20));
          final attendance = await _scopedPages(owners, (group, start, end) {
            var query = client.from('course_attendance').select();
            if (group != null) query = query.inFilter('owner', group);
            return query.order('owner').order('course').range(start, end);
          });
          final byOwner = <String, List<Map<String, dynamic>>>{};
          for (final item in attendance) {
            (byOwner[item['owner'] as String] ??= []).add(item);
          }
          final latest = <String, Map<String, dynamic>>{};
          try {
            final events = await _scopedPages(owners, (group, start, end) {
              var query = client
                  .from('registration_events')
                  .select('owner,kind,occurred_at')
                  .inFilter('kind', ['Submitted', 'Resubmitted']);
              if (group != null) query = query.inFilter('owner', group);
              return query.order('id', ascending: false).range(start, end);
            });
            for (final event in events) {
              latest.putIfAbsent(event['owner'], () => event);
            }
          } catch (error, stack) {
            AppLogger.warning('universityDatabase', error, stack);
          }

          final profileByOwner = <String, Map<String, dynamic>>{};
          try {
            final profiles = await _scopedPages(owners, (group, start, end) {
              var query = client
                  .from('academic_profiles')
                  .select('owner,profile');
              if (group != null) query = query.inFilter('owner', group);
              return query.order('owner').range(start, end);
            });
            for (final p in profiles) {
              if (p['owner'] != null && p['profile'] is Map) {
                profileByOwner[p['owner'].toString()] =
                    Map<String, dynamic>.from(p['profile'] as Map);
              }
            }
          } catch (error, stack) {
            AppLogger.warning('universityDatabase.profiles', error, stack);
          }
          final assignedAdvisorByStudent = <String, String>{};
          try {
            final assignments = await client
                .from('advisor_assignments')
                .select('advisor,student');
            for (final a in assignments) {
              if (a['student'] != null && a['advisor'] != null) {
                assignedAdvisorByStudent[a['student'].toString()] =
                    a['advisor'].toString();
              }
            }
          } catch (_) {}

          final list = rows.map((row) {
            final review = row.remove('student_reviews') as Map?;
            final prof = profileByOwner[row['owner']?.toString() ?? ''];
            final sessions = byOwner[row['owner']] ?? <Map<String, dynamic>>[];
            final held = sessions.fold<int>(
              0,
              (n, r) => n + ((r['held'] as num?)?.toInt() ?? 0),
            );
            final attended = sessions.fold<int>(
              0,
              (n, r) => n + ((r['attended'] as num?)?.toInt() ?? 0),
            );
            final rawCourses = row['courses'];
            final profCourses = prof?['currentTermCourseCodes'];
            final mergedCourses =
                (rawCourses is List && rawCourses.isNotEmpty)
                ? rawCourses.map((e) => e.toString()).toList()
                : (profCourses is List && profCourses.isNotEmpty)
                ? profCourses.map((e) => e.toString()).toList()
                : <String>[];
            return {
              ...row,
              'courses': mergedCourses,
              if (prof?['minorDepartment'] != null)
                'minor': prof!['minorDepartment'],
              if (prof?['currentSemesterNumber'] != null)
                'currentSemesterNumber': prof!['currentSemesterNumber'],
              'advisor': prof?['academicAdvisor']?.toString() ?? '',
              if (assignedAdvisorByStudent[row['owner']?.toString() ?? ''] !=
                  null)
                'advisorOwner':
                    assignedAdvisorByStudent[row['owner']?.toString() ?? ''],
              'submission': latest[row['owner']],
              'status': _derivedStatus({
                ...row,
                'courses': mergedCourses,
                'status': review?['status'],
              }),
              'course_decisions':
                  review?['course_decisions'] ?? prof?['courseDecisions'],
              'rejection_reason':
                  review?['rejection_reason'] ??
                  review?['revision_reason'] ??
                  prof?['rejectionReason'],
              'revision_reason': review?['revision_reason'],
              'revision_course': review?['revision_course'],
              'replacement_course': review?['replacement_course'],
              'note': review?['note'],
              'attendance': held == 0
                  ? '—'
                  : '${(100 * attended / held).round()}%',
              'courseAttendance': sessions,
            };
          }).toList();
          // Merge students saved on this device (e.g. registered here
          // before staff server access was granted) so Admin/Adviser
          // always see every registered student, not only rows the
          // server returns for the current account.
          try {
            final prefs = await SharedPreferences.getInstance();
            final local = _getLocalStudents(prefs);
            final seen = <String>{
              for (final r in list) '${r['owner']}|${r['id']}',
              for (final r in list) '${r['id']}',
            };
            for (final student in local) {
              final key = '${student['owner']}|${student['id']}';
              if (!seen.contains(key) &&
                  !seen.contains('${student['id']}')) {
                list.add(student);
              }
            }
          } catch (error, stack) {
            AppLogger.warning('universityDatabase.mergeLocal', error, stack);
          }
          return list;
        }
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }

    // Local storage fallback (no fake demo seeds)
    try {
      final prefs = await SharedPreferences.getInstance();
      return _getLocalStudents(prefs);
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
      return [];
    }
  }

  List<Map<String, dynamic>> _getLocalStudents(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_kStudentsKey);
      if (raw == null || raw.isEmpty) return [];
      final List<dynamic> list = jsonDecode(raw);
      // Clean and remove any legacy demo students
      final clean = list.map((e) => Map<String, dynamic>.from(e as Map)).where((
        s,
      ) {
        final id = (s['id'] ?? '').toString();
        final owner = (s['owner'] ?? '').toString();
        final name = (s['name'] ?? '').toString();
        final isFake =
            owner.startsWith('demo-student') ||
            id == '20230145' ||
            id == '20230289' ||
            id == '20240112' ||
            id == '20240455' ||
            name.contains('حسام أحمد عبد الرحمن') ||
            name.contains('سارة محمد رحماني');
        return !isFake;
      }).toList();
      for (final student in clean) {
        student['status'] = _derivedStatus(student);
      }
      if (clean.length != list.length) {
        prefs.setString(_kStudentsKey, jsonEncode(clean));
      }
      return clean;
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
      return [];
    }
  }

  /// Delete a student record by ID or owner
  Future<void> deleteStudent(String idOrOwner) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final students = _getLocalStudents(prefs);
      students.removeWhere(
        (s) => s['id'] == idOrOwner || s['owner'] == idOrOwner,
      );
      await prefs.setString(_kStudentsKey, jsonEncode(students));
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        await SupabaseConfig.client!
            .from('student_records')
            .delete()
            .or('id.eq.$idOrOwner,owner.eq.$idOrOwner');
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }
  }

  /// Save or update a real student record
  Future<void> saveOrUpdateStudent({
    required String studentId,
    required String name,
    required String email,
    required String major,
    required double gpa,
    required List<String> currentCourses,
    required String level,
    String? approvalStatus,
    String? attendance,
    Map<String, String>? passedCoursesWithGrades,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final students = _getLocalStudents(prefs);

      final existingIndex = students.indexWhere(
        (s) => s['id'] == studentId || s['email'] == email,
      );

      final Map<String, dynamic> record = {
        'id': studentId,
        'owner': studentId,
        'name': name,
        'email': email,
        'major': major.isNotEmpty ? major : 'MIS',
        'level': level.isNotEmpty ? level : 'Freshman (Year 1)',
        'gpa': gpa,
        'courses': currentCourses,
        'status': approvalStatus != null
            ? canonicalRegistrationStatus(approvalStatus)
            : existingIndex >= 0
            ? _derivedStatus(students[existingIndex])
            : _derivedStatus({'level': level, 'courses': currentCourses}),
        'advisor': existingIndex >= 0
            ? (students[existingIndex]['advisor'] ?? '')
            : '',
        'attendance':
            attendance ??
            (existingIndex >= 0
                ? (students[existingIndex]['attendance'] ?? '—')
                : '—'),
        'warning': gpa > 0.0 && gpa < 2.0,
        'passedCoursesWithGrades':
            passedCoursesWithGrades ??
            (existingIndex >= 0
                ? students[existingIndex]['passedCoursesWithGrades']
                : null),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      if (existingIndex >= 0) {
        students[existingIndex] = record;
      } else {
        students.add(record);
      }

      final ok = await prefs.setString(_kStudentsKey, jsonEncode(students));
      if (!ok) {
        throw StateError('Could not save the student record on this device.');
      }
    } catch (error, stack) {
      AppLogger.error('student.save', error, stack);
      rethrow;
    }

    if (!SupabaseConfig.demo &&
        SupabaseConfig.client?.auth.currentUser != null) {
      try {
        final client = SupabaseConfig.client!;
        final user = client.auth.currentUser!;
        await client.from('student_records').upsert({
          'owner': user.id,
          'id': studentId,
          'name': name,
          'email': email,
          'major': major,
          'level': level,
          'courses': currentCourses,
          'gpa': gpa,
        });
      } catch (error, stack) {
        AppLogger.warning('student.sync', error, stack);
      }
    }
  }

  /// Request revision on student course selection
  Future<void> requestRevision(
    Map<String, dynamic> student,
    String course,
    String? replacement,
    String reason,
  ) async {
    // Adviser may only request a revision (never edit courses) for a
    // year-2+ pending registration, and a reason is required.
    RegistrationPolicy.validateAdviserDecision(
      studentYear: _yearOf(student),
      status: _statusOf(student),
      approve: false,
      revisionReason: reason,
    );
    if (SharedDemo.enabled) {
      await SharedDemo.request('revise', {
        'course': course,
        'replacement': replacement,
        'reason': reason,
      });
      return;
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        await SupabaseConfig.client!.rpc(
          'request_course_revision',
          params: {
            'student': student['owner'],
            'course': course,
            'replacement': replacement,
            'reason': reason,
          },
        );
        try {
          await NotificationsService.instance.addNotification(
            AcademicNotification(
              id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
              titleAr: 'طلب تعديل تسجيل المقررات ⚠️',
              titleEn: 'Registration Revision Requested ⚠️',
              messageAr:
                  'طلب المرشد مراجعة المقرر ($course)${replacement != null ? ' واستبداله بـ ($replacement)' : ''}: $reason',
              messageEn:
                  'Advisor requested revision for $course${replacement != null ? ' (suggested: $replacement)' : ''}: $reason',
              timestamp: DateTime.now(),
              type: NotificationType.warning,
            ),
            recipientOwner: student['owner']?.toString(),
          );
        } catch (_) {}
        await _appendRegistrationAudit({
          'kind': 'adviser_request_revision',
          'actor_role': 'adviser',
          'student_id': student['id'],
          'owner': student['owner'],
          'previous_status': RegistrationPolicy.statusValue(_statusOf(student)),
          'new_status': 'revision_requested',
          'reason': reason,
          'details':
              'Course: $course'
              '${replacement != null ? ' -> $replacement' : ''}',
        });
        return;
      } catch (error, stack) {
        AppLogger.warning('adviserRevision.sync', error, stack);
        if (!await _isLocalStudent(student)) rethrow;
      }
    }

    final studentId = student['id']?.toString() ?? '';
    await _setStudentStatus(studentId, 'revision_requested');
    await _appendRegistrationAudit({
      'kind': 'adviser_request_revision',
      'actor_role': 'adviser',
      'student_id': student['id'],
      'owner': student['owner'],
      'previous_status': RegistrationPolicy.statusValue(_statusOf(student)),
      'new_status': 'revision_requested',
      'reason': reason,
      'details':
          'Course: $course'
          '${replacement != null ? ' -> $replacement' : ''}',
    });
    if (reason.isNotEmpty) {
      final guidance =
          'Revision requested for $course${replacement != null ? ' (suggested: $replacement)' : ''}: $reason';
      await saveAdvisorGuidance(studentId, guidance);
    }
  }

  Future<Map<String, dynamic>?> _lookupStudentForReview(String id) async {
    if (SharedDemo.enabled) {
      final students = await getAllStudents();
      for (final student in students) {
        if (student['id']?.toString() == id ||
            student['owner']?.toString() == id) {
          return student;
        }
      }
      return null;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final student in _getLocalStudents(prefs)) {
        if (student['id']?.toString() == id ||
            student['owner']?.toString() == id) {
          return student;
        }
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final client = SupabaseConfig.client!;
        final row = await client
            .from('student_records')
            .select()
            .eq('id', id)
            .maybeSingle();
        if (row == null) return null;
        final review = await client
            .from('student_reviews')
            .select('status')
            .eq('owner', row['owner'])
            .maybeSingle();
        return {
          ...row,
          'status': _derivedStatus({...row, 'status': review?['status']}),
        };
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }
    return null;
  }

  /// Adviser approval entry point. Only a year-2+ pending_adviser
  /// registration can be approved; first-year records are Admin-finalised
  /// and view-only for the Adviser. Revision requests must go through
  /// [requestRevision] so a reason is always recorded.
  Future<void> updateStudentApprovalStatus(String id, String status) async {
    final canonical = canonicalRegistrationStatus(status);
    if (canonical ==
        RegistrationPolicy.statusValue(RegistrationStatus.revisionRequested)) {
      throw const FormatException(
        'Use requestRevision with a reason to request a revision.',
      );
    }
    if (canonical ==
        RegistrationPolicy.statusValue(RegistrationStatus.approved)) {
      final student = await _lookupStudentForReview(id);
      if (student == null) {
        throw StateError('Student registration not found.');
      }
      RegistrationPolicy.validateAdviserDecision(
        studentYear: _yearOf(student),
        status: _statusOf(student),
        approve: true,
      );
    }
    await _setStudentStatus(id, canonical);
    if (canonical ==
        RegistrationPolicy.statusValue(RegistrationStatus.approved)) {
      await _appendRegistrationAudit({
        'kind': 'adviser_approve_registration',
        'actor_role': 'adviser',
        'student_id': id,
        'new_status': canonical,
      });
    }
  }

  Future<void> _setStudentStatus(String id, String canonicalStatus) async {
    if (SharedDemo.enabled) {
      await SharedDemo.request('approve', {});
      return;
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final client = SupabaseConfig.client!;
        final row = await client
            .from('student_records')
            .select('owner')
            .or('id.eq.$id,owner.eq.$id')
            .maybeSingle();
        if (row != null && row['owner'] != null) {
          final owner = row['owner'].toString();
          await client.from('student_reviews').upsert({
            'owner': owner,
            'status': canonicalStatus,
          }, defaultToNull: false);
          if (canonicalStatus == 'approved') {
            try {
              await NotificationsService.instance.addNotification(
                AcademicNotification(
                  id: 'apr_${DateTime.now().millisecondsSinceEpoch}',
                  titleAr: 'تم اعتماد تسجيلك الدراسي ✅',
                  titleEn: 'Registration Approved ✅',
                  messageAr: 'اعتمد المرشد الأكاديمي خطة مقرراتك لهذا الفصل.',
                  messageEn: 'Your academic advisor approved your course registration.',
                  timestamp: DateTime.now(),
                  type: NotificationType.approval,
                ),
                recipientOwner: owner,
              );
            } catch (_) {}
          }
          return;
        }
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
        rethrow;
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final students = _getLocalStudents(prefs);
      final index = students.indexWhere(
        (s) => s['id']?.toString() == id || s['owner']?.toString() == id,
      );
      if (index >= 0) {
        students[index]['status'] = canonicalStatus;
        await prefs.setString(_kStudentsKey, jsonEncode(students));
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
  }

  /// Save advisor advisory guidance note to a student
  Future<void> saveAdvisorGuidance(String id, String note) async {
    if (SharedDemo.enabled) {
      await SharedDemo.request('note', {'note': note});
      return;
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final client = SupabaseConfig.client!;
        final row = await client
            .from('student_records')
            .select('owner')
            .or('id.eq.$id,owner.eq.$id')
            .maybeSingle();
        if (row != null && row['owner'] != null) {
          final owner = row['owner'].toString();
          await client.from('student_reviews').upsert({
            'owner': owner,
            'note': note,
          }, defaultToNull: false);
          try {
            await NotificationsService.instance.addNotification(
              AcademicNotification(
                id: 'guid_${DateTime.now().millisecondsSinceEpoch}',
                titleAr: 'توجيه جديد من المرشد الأكاديمي 💬',
                titleEn: 'New Guidance from Academic Advisor 💬',
                messageAr: note,
                messageEn: note,
                timestamp: DateTime.now(),
                type: NotificationType.general,
              ),
              recipientOwner: owner,
            );
          } catch (_) {}
          return;
        }
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
        rethrow;
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_kAdvisorNotesPrefix$id', note);
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
  }

  /// Get advisor note for a student
  Future<String?> getAdvisorGuidance(String id) async {
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final client = SupabaseConfig.client!;
        final row = await client
            .from('student_records')
            .select('owner')
            .or('id.eq.$id,owner.eq.$id')
            .maybeSingle();
        final owner = row?['owner']?.toString() ?? id;
        final review = await client
            .from('student_reviews')
            .select('note')
            .eq('owner', owner)
            .maybeSingle();
        final note = review?['note']?.toString();
        if (note != null && note.isNotEmpty) return note;
      } catch (error, stack) {
        AppLogger.warning('universityDatabase.guidance', error, stack);
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('$_kAdvisorNotesPrefix$id');
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
      return null;
    }
  }

  // ==========================================
  // ASSESSMENTS & MIDTERMS / QUIZZES
  // ==========================================

  /// Get recorded coursework, midterm, and quiz marks for a student
  Future<List<Map<String, dynamic>>> getCourseAssessments(
    String studentIdOrOwner,
  ) async {
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final rows = await SupabaseConfig.client!
            .from('course_assessments')
            .select()
            .eq('owner', studentIdOrOwner)
            .order('recorded_at', ascending: false);
        if (rows.isNotEmpty) return rows;
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_kAssessmentsPrefix$studentIdOrOwner');
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> list = jsonDecode(raw);
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }

    return [];
  }

  /// Save or record an assessment score (Midterm, Quiz, Project, etc.)
  Future<void> saveCourseAssessment({
    required String studentIdOrOwner,
    required String course,
    required String title,
    required num score,
    required num maxScore,
  }) async {
    final newMark = {
      'id': 'as_${DateTime.now().millisecondsSinceEpoch}',
      'owner': studentIdOrOwner,
      'course': course,
      'title': title,
      'score': score,
      'max_score': maxScore,
      'is_current': true,
      'recorded_at': DateTime.now().toIso8601String(),
    };

    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        await SupabaseConfig.client!.rpc(
          'save_course_assessment',
          params: {
            'p_owner': studentIdOrOwner,
            'p_course': course,
            'p_title': title,
            'p_score': score,
            'p_max_score': maxScore,
          },
        );
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final current = await getCourseAssessments(studentIdOrOwner);
      current.insert(0, newMark);
      await prefs.setString(
        '$_kAssessmentsPrefix$studentIdOrOwner',
        jsonEncode(current),
      );
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
  }

  // ==========================================
  // ACADEMIC WARNINGS & DROP-RISK ALERTS
  // ==========================================

  /// Get warnings issued to a student
  Future<List<Map<String, dynamic>>> getCourseWarnings(
    String studentIdOrOwner,
  ) async {
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final rows = await SupabaseConfig.client!
            .from('course_warnings')
            .select()
            .eq('owner', studentIdOrOwner)
            .order('created_at', ascending: false);
        if (rows.isNotEmpty) return rows;
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_kWarningsPrefix$studentIdOrOwner');
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> list = jsonDecode(raw);
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }

    return [];
  }

  /// Send an academic warning to a student regarding low marks or risk of failing
  Future<void> sendStudentWarning({
    required String studentIdOrOwner,
    required String course,
    required String message,
    required List<dynamic> evidence,
    List<String>? assessmentIds,
  }) async {
    final warning = {
      'id': 'warn_${DateTime.now().millisecondsSinceEpoch}',
      'owner': studentIdOrOwner,
      'course': course,
      'message': message,
      'evidence': evidence,
      'created_at': DateTime.now().toIso8601String(),
    };

    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        await SupabaseConfig.client!.rpc(
          'send_course_warning',
          params: {
            'p_owner': studentIdOrOwner,
            'p_course': course,
            'p_message': message,
            'p_assessment_ids': assessmentIds ?? [],
          },
        );
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final current = await getCourseWarnings(studentIdOrOwner);
      current.insert(0, warning);
      await prefs.setString(
        '$_kWarningsPrefix$studentIdOrOwner',
        jsonEncode(current),
      );

      // Also flag student record with warning
      final students = _getLocalStudents(prefs);
      final idx = students.indexWhere(
        (s) => s['id'] == studentIdOrOwner || s['owner'] == studentIdOrOwner,
      );
      if (idx >= 0) {
        students[idx]['warning'] = true;
        students[idx]['latestWarning'] = message;
        await prefs.setString(_kStudentsKey, jsonEncode(students));
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
  }

  // ==========================================
  // STUDENT PROFILE & ATTENDANCE
  // ==========================================

  /// Get student profile details
  Future<Map<String, dynamic>?> getStudentProfile(
    String studentIdOrOwner,
  ) async {
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final row = await SupabaseConfig.client!
            .from('academic_profiles')
            .select('profile')
            .eq('owner', studentIdOrOwner)
            .maybeSingle();
        if (row != null && row['profile'] != null) return row;
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }

    try {
      final all = await getAllStudents();
      final s = all.firstWhere(
        (st) => st['id'] == studentIdOrOwner || st['owner'] == studentIdOrOwner,
        orElse: () => {},
      );
      if (s.isNotEmpty) {
        return {
          'profile': {
            'studentName': s['name'] ?? '',
            'studentId': s['id'] ?? studentIdOrOwner,
            'degreeProgram': s['major'] != null
                ? 'برنامج ${s['major']}'
                : 'البرنامج الأكاديمي',
            'majorDepartment': s['major'] ?? 'عام',
            'minorDepartment': '—',
            'academicYear': s['level'] ?? 'الفرقة الأولى',
            'currentSemesterNumber': 1,
            'academicAdvisor': s['advisor'] ?? 'المرشد الأكاديمي للقسم',
            'cumulativeGpa': (s['gpa'] as num?)?.toDouble() ?? 0.0,
            'passedCoursesWithGrades':
                s['passedCoursesWithGrades'] ?? <String, String>{},
            'currentTermCourseCodes': s['courses'] ?? <String>[],
            'registrationStatus': _derivedStatus(s),
          },
        };
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }

    return null;
  }

  /// Get attendance breakdown per course
  Future<List<Map<String, dynamic>>> getStudentAttendance(
    String studentIdOrOwner,
    dynamic courses,
  ) async {
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        final rows = await SupabaseConfig.client!
            .from('course_attendance')
            .select()
            .eq('owner', studentIdOrOwner)
            .order('course');
        if (rows.isNotEmpty) return rows;
      } catch (error, stack) {
        AppLogger.warning('attendance.load', error, stack);
      }
    }

    // Locally imported attendance (CSV) for this student.
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_kAttendancePrefix$studentIdOrOwner');
      if (raw != null && raw.isNotEmpty) {
        final rows = (jsonDecode(raw) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (rows.isNotEmpty) return rows;
      }
    } catch (error, stack) {
      AppLogger.error('attendance.localLoad', error, stack);
      rethrow;
    }

    final courseList = courses is List && courses.isNotEmpty
        ? List<String>.from(courses)
        : <String>[];
    return courseList.map((c) {
      return {'owner': studentIdOrOwner, 'course': c, 'held': 0, 'attended': 0};
    }).toList();
  }

  /// Clear all mock and stored data to start 100% fresh
  Future<void> resetAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kStudentsKey);
      await prefs.remove(_kRegistrationAuditKey);
      await prefs.remove('saved_academic_profile');
      await prefs.remove('registered_students_emails');
      final keys = prefs
          .getKeys()
          .where(
            (k) =>
                k.startsWith(_kUserRolePrefix) ||
                k.startsWith('is_registered_') ||
                k.startsWith(_kAdvisorNotesPrefix) ||
                k.startsWith(_kAssessmentsPrefix) ||
                k.startsWith(_kWarningsPrefix) ||
                k.startsWith(_kAttendancePrefix),
          )
          .toList();
      for (final k in keys) {
        await prefs.remove(k);
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
  }

  // ==========================================
  // SEMESTER TIMETABLE MANAGEMENT & REALTIME SYNC
  // ==========================================

  /// Get published semester timetable slots.
  ///
  /// Returns an empty list when nothing has been published/imported yet;
  /// timetable times are never invented locally.
  Future<List<TimetableSlot>> getSemesterTimetable({String? semester}) async {
    final prefs = await SharedPreferences.getInstance();
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        var query = SupabaseConfig.client!.from('semester_timetables').select();
        if (semester != null && semester.isNotEmpty && semester != 'All') {
          query = query.eq('semester', semester);
        }
        final rows = await query.order('day_index').order('start_time');
        final slots = rows.map((row) {
          final m = Map<String, dynamic>.from(row);
          return TimetableSlot.fromJson({
            'id': m['id'],
            'courseCode': m['course_code'],
            'dayNameAr': m['day_name_ar'],
            'dayNameEn': m['day_name_en'],
            'dayIndex': m['day_index'],
            'startTime': m['start_time'],
            'endTime': m['end_time'],
            'isOnline': m['is_online'],
            'hallOrLink': m['hall_or_link'],
            'instructor': m['instructor'],
            'section': m['section'],
            'semester': m['semester'],
            'isLab': m['is_lab'],
          });
        }).toList();
        if (semester == null || semester.isEmpty || semester == 'All') {
          await prefs.setString(
            _kOfficialSemesterTimetableKey,
            jsonEncode(slots.map((s) => s.toJson()).toList()),
          );
        }
        return slots;
      } catch (error, stack) {
        AppLogger.warning('timetable.remoteLoad', error, stack);
      }
    }

    final raw = prefs.getString(_kOfficialSemesterTimetableKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Stored timetable is not a list.');
      }
      final slots = decoded
          .map(
            (e) => TimetableSlot.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      if (semester != null && semester.isNotEmpty && semester != 'All') {
        return slots.where((slot) => slot.semester == semester).toList();
      }
      return slots;
    } catch (error, stack) {
      AppLogger.error('timetable.load', error, stack);
      rethrow;
    }
  }

  /// Save or publish official semester timetable
  Future<void> saveSemesterTimetable(
    List<TimetableSlot> slots, {
    String? publishedBy,
    String? semester,
    bool notifyStudents = true,
  }) async {
    final sem =
        semester ??
        (slots.isNotEmpty ? slots.first.semester : 'خريف 2026 (Fall 2026)');
    final publisher = publishedBy ?? 'إدارة الكلية والمرشد الأكاديمي';
    final meta = {
      'publishedBy': publisher,
      'publishedAt': DateTime.now().toIso8601String(),
      'semester': sem,
      'count': slots.length,
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(slots.map((s) => s.toJson()).toList());
      await prefs.setString(_kOfficialSemesterTimetableKey, raw);
      await prefs.setString(_kTimetablePublishMetaKey, jsonEncode(meta));
    } catch (error, stack) {
      AppLogger.error('timetable.save', error, stack);
      rethrow;
    }

    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        final client = SupabaseConfig.client!;
        await client.from('semester_timetables').delete().eq('semester', sem);
        if (slots.isNotEmpty) {
          await client.from('semester_timetables').upsert([
            for (final s in slots)
              {
                'id': s.id,
                'course_code': s.courseCode,
                'day_name_ar': s.dayNameAr,
                'day_name_en': s.dayNameEn,
                'day_index': s.dayIndex,
                'start_time': s.startTime,
                'end_time': s.endTime,
                'is_online': s.isOnline,
                'hall_or_link': s.hallOrLink,
                'instructor': s.instructor,
                'section': s.section ?? '',
                'semester': s.semester,
                'is_lab': s.isLab,
                'updated_at': DateTime.now().toIso8601String(),
              },
          ]);
        }
        await client.from('college_settings').upsert({
          'key': 'timetable_publish_meta',
          'value': meta,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (error, stack) {
        AppLogger.warning('timetable.sync', error, stack);
      }
    }

    if (notifyStudents) {
      try {
        await NotificationsService.instance.addNotification(
          AcademicNotification(
            id: 'timetable_${DateTime.now().millisecondsSinceEpoch}',
            titleAr: 'تحديث ونشر الجدول الدراسي 📅',
            titleEn: 'Semester Timetable Published 📅',
            messageAr:
                'قام $publisher بنشر وتحديث جدول المحاضرات والسكاشن لفصل ($sem). تم تحديث جدولك تلقائياً.',
            messageEn:
                '$publisher published the updated timetable for ($sem). Your schedule has been updated automatically.',
            timestamp: DateTime.now(),
            type: NotificationType.general,
          ),
          targetRole: 'student',
        );
      } catch (error, stack) {
        AppLogger.warning('universityDatabase', error, stack);
      }
    }

    timetableUpdateNotifier.value = DateTime.now();
  }

  /// Get metadata about last timetable publish
  Future<Map<String, dynamic>?> getLastTimetablePublishInfo() async {
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        final row = await SupabaseConfig.client!
            .from('college_settings')
            .select('value')
            .eq('key', 'timetable_publish_meta')
            .maybeSingle();
        if (row?['value'] is Map) {
          return Map<String, dynamic>.from(row!['value'] as Map);
        }
      } catch (error, stack) {
        AppLogger.warning('timetable.metaLoad', error, stack);
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kTimetablePublishMetaKey);
      if (raw != null && raw.isNotEmpty) {
        return Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
    return null;
  }

  /// Add or update a single timetable slot
  Future<void> addOrUpdateTimetableSlot(
    TimetableSlot slot, {
    String? publisher,
  }) async {
    final current = await getSemesterTimetable(semester: slot.semester);
    final idx = current.indexWhere((s) => s.id == slot.id);
    if (idx >= 0) {
      current[idx] = slot;
    } else {
      current.add(slot);
    }
    await saveSemesterTimetable(
      current,
      publishedBy: publisher,
      semester: slot.semester,
      notifyStudents: true,
    );
  }

  /// Delete a single timetable slot
  Future<void> deleteTimetableSlot(String slotId, {String? publisher}) async {
    final current = await getSemesterTimetable();
    final target = current.where((s) => s.id == slotId).firstOrNull;
    final sem = target?.semester;
    final remaining = current
        .where((s) => s.id != slotId && (sem == null || s.semester == sem))
        .toList();
    await saveSemesterTimetable(
      remaining,
      publishedBy: publisher,
      semester: sem,
      notifyStudents: true,
    );
  }

  static const String _kAdvisorOfficeHoursKey = 'advisor_office_hours_db';

  /// Published academic calendar dates, or an empty map when Admin has
  /// not published any yet. Exam/deadline dates are never invented here.
  Future<Map<String, DateTime>> getAcademicCalendarDates({
    bool includeDrafts = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        final events = await SupabaseConfig.client!
            .from('academic_calendar_events')
            .select('key, event_date, status');
        final map = <String, DateTime>{};
        for (final row in events as List) {
          final r = row as Map;
          final status = r['status']?.toString() ?? 'published';
          if (!includeDrafts && status != 'published') continue;
          final dt = DateTime.tryParse(r['event_date']?.toString() ?? '');
          if (dt != null && r['key'] != null) {
            map[r['key'].toString()] = dt;
          }
        }
        if (map.isNotEmpty) {
          await prefs.setString(
            _kAcademicCalendarDatesKey,
            jsonEncode({
              for (final e in map.entries) e.key: e.value.toIso8601String(),
            }),
          );
          return map;
        }
      } catch (error, stack) {
        AppLogger.warning('calendar.eventsTableLoad', error, stack);
      }
      try {
        final row = await SupabaseConfig.client!
            .from('college_settings')
            .select('value')
            .eq('key', 'academic_calendar_dates')
            .maybeSingle();
        if (row?['value'] is Map) {
          final map = Map<String, dynamic>.from(row!['value'] as Map);
          await prefs.setString(_kAcademicCalendarDatesKey, jsonEncode(map));
          return {
            for (final entry in map.entries)
              if (DateTime.tryParse(entry.value?.toString() ?? '') != null)
                entry.key: DateTime.parse(entry.value.toString()),
          };
        }
      } catch (error, stack) {
        AppLogger.warning('calendar.remoteLoad', error, stack);
      }
    }

    final raw = prefs.getString(_kAcademicCalendarDatesKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return {
        for (final entry in map.entries)
          if (DateTime.tryParse(entry.value?.toString() ?? '') != null)
            entry.key: DateTime.parse(entry.value.toString()),
      };
    } catch (error, stack) {
      AppLogger.error('calendar.load', error, stack);
      rethrow;
    }
  }

  /// Save & publish (or save as draft) updated academic calendar milestone dates.
  Future<void> saveAcademicCalendarDates(
    Map<String, DateTime> dates, {
    String? publishedBy,
    bool notifyStudents = true,
    String status = 'published',
  }) async {
    final payload = {
      for (final entry in dates.entries)
        entry.key: entry.value.toIso8601String(),
    };
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(
        _kAcademicCalendarDatesKey,
        jsonEncode(payload),
      );
      if (!ok) {
        throw StateError('Could not save calendar dates on this device.');
      }
    } catch (error, stack) {
      AppLogger.error('calendar.save', error, stack);
      rethrow;
    }

    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      final client = SupabaseConfig.client!;
      try {
        for (final entry in dates.entries) {
          await client.from('academic_calendar_events').upsert({
            'key': entry.key,
            'event_date': entry.value.toIso8601String().split('T').first,
            'status': status,
            'updated_at': DateTime.now().toIso8601String(),
          });
        }
      } catch (error, stack) {
        AppLogger.warning('calendar.eventsTableSave', error, stack);
      }
      try {
        await client.from('college_settings').upsert({
          'key': 'academic_calendar_dates',
          'value': payload,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (error, stack) {
        AppLogger.warning('calendar.remoteSave', error, stack);
      }
    }
    calendarUpdateNotifier.value = DateTime.now();
    if (notifyStudents) {
      final publisher = publishedBy ?? 'إدارة الكلية';
      await NotificationsService.instance.addNotification(
        AcademicNotification(
          id: 'cal_${DateTime.now().millisecondsSinceEpoch}',
          titleAr: 'تحديث التقويم الأكاديمي الرسمي ⏳',
          titleEn: 'Official Academic Calendar Updated ⏳',
          messageAr:
              'قام ($publisher) بتحديث مواعيد الحذف والإضافة والامتحانات في التقويم الأكاديمي.',
          messageEn:
              '$publisher updated the official registration and examination deadlines.',
          timestamp: DateTime.now(),
          type: NotificationType.deadline,
        ),
        targetRole: 'student',
      );
    }
  }

  // ---- Advisor Office Hours ------------------------------------------------

  Future<List<Map<String, dynamic>>> getAdvisorOfficeHours({
    String? role,
    String? userId,
  }) async {
    final effectiveRole = (role ?? SupabaseConfig.role).trim().toLowerCase();
    final effectiveUid =
        userId ??
        SupabaseConfig.client?.auth.currentUser?.id ??
        'local-$effectiveRole';
    List<Map<String, dynamic>> all = [];
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        final rows = await SupabaseConfig.client!
            .from('advisor_office_hours')
            .select()
            .order('created_at', ascending: false);
        all = (rows as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (error, stack) {
        AppLogger.warning('officeHours.remoteLoad', error, stack);
      }
    }
    if (all.isEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_kAdvisorOfficeHoursKey);
        if (raw != null && raw.isNotEmpty) {
          all = (jsonDecode(raw) as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      } catch (error, stack) {
        AppLogger.warning('officeHours.localLoad', error, stack);
      }
    }
    if (effectiveRole == 'admin') return all;
    if (effectiveRole == 'advisor' || effectiveRole == 'adviser') {
      return all.where((r) {
        return r['advisor_id']?.toString() == effectiveUid ||
            r['status']?.toString() == 'published';
      }).toList();
    }
    return all.where((r) => r['status']?.toString() == 'published').toList();
  }

  Future<void> saveAdvisorOfficeHour({
    String? id,
    required String title,
    required String dayName,
    required String timeRange,
    String locationOrLink = '',
    String status = 'published',
    String? roleOverride,
    String? userIdOverride,
    String? advisorNameOverride,
  }) async {
    final role = (roleOverride ?? SupabaseConfig.role).trim().toLowerCase();
    if (role != 'admin' && role != 'advisor' && role != 'adviser') {
      throw StateError('Only Advisors or Admin can manage office hours.');
    }
    final uid =
        userIdOverride ??
        SupabaseConfig.client?.auth.currentUser?.id ??
        'local-$role';
    final now = DateTime.now().toIso8601String();
    final record = <String, dynamic>{
      'id': id ?? 'oh_${DateTime.now().millisecondsSinceEpoch}',
      'advisor_id': uid,
      'advisor_name':
          advisorNameOverride ??
          SupabaseConfig.client?.auth.currentUser?.userMetadata?['full_name']
              ?.toString() ??
          'Academic Advisor',
      'title': title.trim(),
      'day_name': dayName.trim(),
      'time_range': timeRange.trim(),
      'location_or_link': locationOrLink.trim(),
      'status': status,
      'updated_at': now,
    };

    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      await SupabaseConfig.client!.from('advisor_office_hours').upsert({
        ...record,
        if (id == null) 'created_at': now,
      });
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAdvisorOfficeHoursKey);
    final list = raw != null && raw.isNotEmpty
        ? (jsonDecode(raw) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList()
        : <Map<String, dynamic>>[];
    final idx = list.indexWhere((e) => e['id'] == record['id']);
    if (idx >= 0) {
      list[idx] = record;
    } else {
      list.insert(0, record);
    }
    await prefs.setString(_kAdvisorOfficeHoursKey, jsonEncode(list));
  }

  Future<void> deleteAdvisorOfficeHour(
    String id, {
    String? roleOverride,
  }) async {
    final role = (roleOverride ?? SupabaseConfig.role).trim().toLowerCase();
    if (role != 'admin' && role != 'advisor' && role != 'adviser') {
      throw StateError('Only Advisors or Admin can delete office hours.');
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      await SupabaseConfig.client!
          .from('advisor_office_hours')
          .delete()
          .eq('id', id);
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAdvisorOfficeHoursKey);
    if (raw != null && raw.isNotEmpty) {
      final list = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .where((e) => e['id'] != id)
          .toList();
      await prefs.setString(_kAdvisorOfficeHoursKey, jsonEncode(list));
    }
  }

  /// Get persisted course section open/closed status map
  Future<Map<String, bool>> getCourseSectionStatuses() async {
    final prefs = await SharedPreferences.getInstance();
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        final row = await SupabaseConfig.client!
            .from('college_settings')
            .select('value')
            .eq('key', 'course_section_statuses')
            .maybeSingle();
        if (row?['value'] is Map) {
          final decoded = Map<String, dynamic>.from(row!['value'] as Map);
          await prefs.setString(_kCourseSectionsKey, jsonEncode(decoded));
          return decoded.map((k, v) => MapEntry(k, v == true));
        }
      } catch (error, stack) {
        AppLogger.warning('courseSections.remoteLoad', error, stack);
      }
    }

    try {
      final raw = prefs.getString(_kCourseSectionsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        return decoded.map((k, v) => MapEntry(k, v == true));
      }
    } catch (error, stack) {
      AppLogger.warning('universityDatabase', error, stack);
    }
    return {};
  }

  /// Persist section open/closed toggle from Admin panel
  Future<void> setCourseSectionStatus(String courseCode, bool isOpen) async {
    final current = await getCourseSectionStatuses();
    current[courseCode] = isOpen;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(
        _kCourseSectionsKey,
        jsonEncode(current),
      );
      if (!ok) {
        throw StateError('Could not save the section status on this device.');
      }
    } catch (error, stack) {
      AppLogger.error('courseSections.save', error, stack);
      rethrow;
    }

    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        await SupabaseConfig.client!.from('college_settings').upsert({
          'key': 'course_section_statuses',
          'value': current,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (error, stack) {
        AppLogger.warning('courseSections.remoteSave', error, stack);
      }
    }
  }
}
