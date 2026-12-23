import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/registration/registration_policy.dart';
import '../../../../core/services/shared_demo.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import '../../data/academix_courses_catalog.dart';
import '../../data/models/academic_course.dart';

class AcademicProfileState extends Equatable {
  final String studentName;
  final String studentId;
  final String academicYear;
  final int
  currentSemesterNumber; // 1 (Fall / الترم الأول) or 2 (Spring / الترم الثاني)
  final String academicAdvisor;
  final String degreeProgram;
  final String
  majorDepartment; // Always 'Management' (main specialisation)
  final String
  minorDepartment; // Sub-specialisation within Management
  final Map<String, String> passedCoursesWithGrades; // courseCode -> grade
  final Set<String> currentTermCourseCodes;
  final bool isGraduating;
  final bool hasCompletedSetup;
  final RegistrationStatus registrationStatus;
  final Map<String, Map<String, dynamic>> courseDecisions;
  final String? rejectionReason;

  const AcademicProfileState({
    this.studentName = '',
    this.studentId = '',
    this.academicYear = 'Freshman (Year 1)',
    this.currentSemesterNumber = 1,
    this.academicAdvisor = '',
    this.degreeProgram = 'B.Sc. BIS (Business Information Systems)',
    this.majorDepartment = 'Management',
    this.minorDepartment = 'MIS',
    this.passedCoursesWithGrades = const {},
    this.currentTermCourseCodes = const {},
    this.isGraduating = false,
    this.hasCompletedSetup = false,
    this.registrationStatus = RegistrationStatus.draft,
    this.courseDecisions = const {},
    this.rejectionReason,
  });

  int get graduationCreditHours => RegistrationPolicy.graduationCreditHours;

  int get remainingCreditHours => (graduationCreditHours - completedCredits)
      .clamp(0, graduationCreditHours);

  bool get isFirstYear => numericYearLevel <= 1;

  bool get isRegistrationLocked =>
      RegistrationPolicy.isLocked(registrationStatus);

  /// Only a year-2+ student whose registration is not yet approved may pick
  /// or edit term courses. First-year registration belongs to the Advisor.
  bool get canSelfRegister => RegistrationPolicy.canEditCourses(
    actor: RegistrationActorRole.student,
    studentYear: numericYearLevel,
    status: registrationStatus,
  );

  String courseDecisionStatus(String code) {
    final explicit = courseDecisions[code]?['status']?.toString().toLowerCase();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return switch (registrationStatus) {
      RegistrationStatus.approved || RegistrationStatus.adminRegistered => 'approved',
      RegistrationStatus.rejected || RegistrationStatus.revisionRequested => 'rejected',
      RegistrationStatus.pendingAdviser => 'pending_adviser',
      RegistrationStatus.draft => 'draft',
    };
  }

  String? courseRejectionReason(String code) {
    final explicit = courseDecisions[code]?['reason']?.toString().trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (courseDecisionStatus(code) == 'rejected') {
      final overall = rejectionReason?.trim();
      if (overall != null && overall.isNotEmpty) return overall;
    }
    return null;
  }

  /// Courses actually enrolled (approved by Advisor or legacy admin_registered).
  /// Pending and rejected courses are strictly excluded.
  Set<String> get approvedTermCourseCodes => currentTermCourseCodes
      .where((code) => courseDecisionStatus(code) == 'approved')
      .toSet();

  /// Courses submitted by a Year 2+ student awaiting Advisor approval.
  Set<String> get pendingTermCourseCodes => currentTermCourseCodes
      .where((code) => courseDecisionStatus(code) == 'pending_adviser')
      .toSet();

  /// Courses rejected by the Advisor.
  Set<String> get rejectedTermCourseCodes => currentTermCourseCodes
      .where((code) => courseDecisionStatus(code) == 'rejected')
      .toSet();

  /// Credit hours for approved/enrolled courses only.
  int get approvedTermCredits {
    int sum = 0;
    for (final code in approvedTermCourseCodes) {
      final course = AcademixCoursesCatalog.allCourses.firstWhere(
        (c) => c.code == code,
        orElse: () => AcademicCourse(
          code: code,
          nameEn: code,
          nameAr: code,
          credits: 3,
          category: 'Major',
        ),
      );
      sum += course.credits;
    }
    return sum;
  }

  // Calculate Cumulative GPA based on passed & attempted courses
  double get cumulativeGpa {
    if (passedCoursesWithGrades.isEmpty) return 0.0;
    double totalPoints = 0.0;
    int attemptedCredits = 0;

    for (final entry in passedCoursesWithGrades.entries) {
      final course = AcademixCoursesCatalog.allCourses.firstWhere(
        (c) => c.code == entry.key,
        orElse: () => AcademicCourse(
          code: entry.key,
          nameEn: entry.key,
          nameAr: entry.key,
          credits: 3,
          category: 'Major',
        ),
      );

      final record = PassedCourseRecord(course: course, grade: entry.value);
      totalPoints += record.gradePoints * course.credits;
      attemptedCredits += course.credits;
    }

    if (attemptedCredits == 0) return 0.0;
    final gpa = totalPoints / attemptedCredits;
    return double.parse(gpa.toStringAsFixed(2));
  }

  // Calculate total completed credits (only passing grades, grade != 'F')
  int get completedCredits {
    int sum = 0;
    for (final entry in passedCoursesWithGrades.entries) {
      if (entry.value == 'F') continue;
      final course = AcademixCoursesCatalog.allCourses.firstWhere(
        (c) => c.code == entry.key,
        orElse: () => AcademicCourse(
          code: entry.key,
          nameEn: entry.key,
          nameAr: entry.key,
          credits: 3,
          category: 'Major',
        ),
      );
      sum += course.credits;
    }
    return sum;
  }

  // Total credits in current semester
  int get currentTermCredits {
    int sum = 0;
    for (final code in currentTermCourseCodes) {
      final course = AcademixCoursesCatalog.allCourses.firstWhere(
        (c) => c.code == code,
        orElse: () => AcademicCourse(
          code: code,
          nameEn: code,
          nameAr: code,
          credits: 3,
          category: 'Major',
        ),
      );
      sum += course.credits;
    }
    return sum;
  }

  // Check Academix bylaws registration limits (6 to 19 hours)
  bool get isSummer => currentSemesterNumber == 3;
  int get regularLimit => isSummer ? 9 : 19;
  int get graduationLimit => isSummer ? 11 : 21;
  bool get isCreditLoadNormal =>
      (isSummer ? currentTermCredits > 0 : currentTermCredits >= 6) &&
      currentTermCredits <= regularLimit;
  bool get isUnderloaded =>
      !isSummer && currentTermCredits > 0 && currentTermCredits < 6;
  bool get isOverloaded => currentTermCredits > regularLimit;

  /// Returns numeric level (1, 2, 3, 4) from the academic year text
  int get numericYearLevel =>
      RegistrationPolicy.yearLevelFromText(academicYear);

  /// List of previous courses from earlier semesters that the student did NOT pass (either missing or grade F)
  List<AcademicCourse> getFailedOrUnpassedCourses() {
    final expected = AcademixCoursesCatalog.getPreviousExpectedCourses(
      currentYear: numericYearLevel,
      currentSemester: currentSemesterNumber,
      major: majorDepartment,
      minor: minorDepartment,
    );

    return expected.where((c) {
      final grade = passedCoursesWithGrades[c.code];
      return grade == null || grade == 'F';
    }).toList();
  }

  bool hasPassed(String code) => const {
    'A+',
    'A',
    'B+',
    'B',
    'C+',
    'C',
    'D+',
    'D',
  }.contains(passedCoursesWithGrades[code]);

  bool meetsPrerequisites(AcademicCourse course) =>
      course.prerequisites.every(hasPassed) &&
      completedCredits >= course.minEarnedCredits;

  Set<String> newlySatisfiedPrerequisites(Set<String> selection) {
    final result = <String>{};
    final projectedCredits = completedCredits +
        AcademixCoursesCatalog.allCourses
            .where((c) => selection.contains(c.code) && !hasPassed(c.code))
            .fold<int>(0, (sum, c) => sum + c.credits);
    for (var year = 1; year <= 4; year++) {
      for (var term = 1; term <= 2; term++) {
        final courses = AcademixCoursesCatalog.getCoursesForSemester(
          year: year,
          semester: term,
          major: majorDepartment,
          minor: minorDepartment,
        );
        for (final course in courses) {
          if (hasPassed(course.code) || selection.contains(course.code)) {
            continue;
          }
          if (!meetsPrerequisites(course) &&
              projectedCredits >= course.minEarnedCredits &&
              course.prerequisites.every(
                (code) => hasPassed(code) || selection.contains(code),
              )) {
            result.add(course.code);
          }
        }
      }
    }
    return result;
  }

  List<AcademicCourse> get designatedTermCourses =>
      AcademixCoursesCatalog.getCoursesForSemester(
        year: numericYearLevel,
        semester: currentSemesterNumber,
        major: majorDepartment,
        minor: minorDepartment,
      );

  /// Curriculum eligibility; summer offerings require a published schedule.
  List<AcademicCourse> get eligibleTermCourses {
    if (isSummer) return [];
    final candidates = <String, AcademicCourse>{
      for (final c in [
        ...getFailedOrUnpassedCourses(),
        ...designatedTermCourses,
      ])
        c.code: c,
    };
    return candidates.values
        .where((c) => !hasPassed(c.code) && meetsPrerequisites(c))
        .toList();
  }

  AcademicProfileState reconcileTermCourses() {
    // A submitted/approved/admin-registered registration is locked as-is.
    if (isRegistrationLocked) return this;
    // First-year courses are registered by Admin only; until then the
    // student profile carries no self-selected term courses.
    if (isFirstYear) {
      return currentTermCourseCodes.isEmpty
          ? this
          : copyWith(currentTermCourseCodes: const {});
    }
    final allowed = eligibleTermCourses.map((c) => c.code).toSet();
    return copyWith(
      currentTermCourseCodes: currentTermCourseCodes.intersection(allowed),
    );
  }

  AcademicProfileState copyWith({
    String? studentName,
    String? studentId,
    String? academicYear,
    int? currentSemesterNumber,
    String? academicAdvisor,
    String? degreeProgram,
    String? majorDepartment,
    String? minorDepartment,
    Map<String, String>? passedCoursesWithGrades,
    Set<String>? currentTermCourseCodes,
    bool? isGraduating,
    bool? hasCompletedSetup,
    RegistrationStatus? registrationStatus,
    Map<String, Map<String, dynamic>>? courseDecisions,
    String? rejectionReason,
    bool clearRejectionReason = false,
  }) {
    return AcademicProfileState(
      studentName: studentName ?? this.studentName,
      studentId: studentId ?? this.studentId,
      academicYear: academicYear ?? this.academicYear,
      currentSemesterNumber:
          currentSemesterNumber ?? this.currentSemesterNumber,
      academicAdvisor: academicAdvisor ?? this.academicAdvisor,
      degreeProgram: degreeProgram ?? this.degreeProgram,
      majorDepartment: AcademixCoursesCatalog.mainSpecialization,
      minorDepartment: AcademixCoursesCatalog.normalizeSubSpecialization(
        majorDepartment ?? this.majorDepartment,
        minorDepartment ?? this.minorDepartment,
      ),
      passedCoursesWithGrades:
          passedCoursesWithGrades ?? this.passedCoursesWithGrades,
      currentTermCourseCodes:
          currentTermCourseCodes ?? this.currentTermCourseCodes,
      isGraduating: isGraduating ?? this.isGraduating,
      hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
      registrationStatus: registrationStatus ?? this.registrationStatus,
      courseDecisions: courseDecisions ?? this.courseDecisions,
      rejectionReason: clearRejectionReason
          ? null
          : (rejectionReason ?? this.rejectionReason),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'studentName': studentName,
      'studentId': studentId,
      'academicYear': academicYear,
      'currentSemesterNumber': currentSemesterNumber,
      'academicAdvisor': academicAdvisor,
      'degreeProgram': degreeProgram,
      'majorDepartment': majorDepartment,
      'minorDepartment': minorDepartment,
      'passedCoursesWithGrades': passedCoursesWithGrades,
      'currentTermCourseCodes': currentTermCourseCodes.toList(),
      'isGraduating': isGraduating,
      'hasCompletedSetup': hasCompletedSetup,
      'registrationStatus': RegistrationPolicy.statusValue(registrationStatus),
      'courseDecisions': courseDecisions,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
    };
  }

  factory AcademicProfileState.fromJson(Map<String, dynamic> json) {
    final rawDecisions = json['courseDecisions'] as Map?;
    final parsedDecisions = <String, Map<String, dynamic>>{};
    if (rawDecisions != null) {
      for (final entry in rawDecisions.entries) {
        if (entry.value is Map) {
          parsedDecisions[entry.key.toString()] = Map<String, dynamic>.from(
            entry.value as Map,
          );
        }
      }
    }
    return AcademicProfileState(
      studentName: json['studentName'] as String? ?? '',
      studentId: json['studentId'] as String? ?? '',
      academicYear: json['academicYear'] as String? ?? 'Freshman (Year 1)',
      currentSemesterNumber: json['currentSemesterNumber'] as int? ?? 1,
      academicAdvisor: json['academicAdvisor'] as String? ?? '',
      degreeProgram:
          json['degreeProgram'] as String? ??
          'B.Sc. BIS (Business Information Systems)',
      // Migration: Management is the main specialisation; a legacy
      // major value becomes the sub-specialisation within it.
      majorDepartment: AcademixCoursesCatalog.mainSpecialization,
      minorDepartment: AcademixCoursesCatalog.normalizeSubSpecialization(
        json['majorDepartment'] as String?,
        json['minorDepartment'] as String?,
      ),
      passedCoursesWithGrades:
          (json['passedCoursesWithGrades'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v.toString()),
          ) ??
          const {},
      currentTermCourseCodes:
          (json['currentTermCourseCodes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const {},
      isGraduating: json['isGraduating'] as bool? ?? false,
      hasCompletedSetup: json['hasCompletedSetup'] as bool? ?? false,
      registrationStatus: RegistrationPolicy.statusFromText(
        json['registrationStatus'] ?? json['status'],
      ),
      courseDecisions: parsedDecisions,
      rejectionReason: json['rejectionReason'] as String?,
    );
  }

  @override
  List<Object?> get props => [
    studentName,
    studentId,
    academicYear,
    currentSemesterNumber,
    academicAdvisor,
    degreeProgram,
    majorDepartment,
    minorDepartment,
    passedCoursesWithGrades,
    currentTermCourseCodes,
    isGraduating,
    hasCompletedSetup,
    registrationStatus,
    courseDecisions,
    rejectionReason,
  ];
}

class AcademicProfileCubit extends Cubit<AcademicProfileState> {
  AcademicProfileCubit() : super(const AcademicProfileState());

  String? get _storageKey {
    if (SharedDemo.enabled) return null;
    if (SupabaseConfig.demo) return 'saved_academic_profile';
    final id = SupabaseConfig.client?.auth.currentUser?.id;
    return id == null ? null : 'saved_academic_profile_$id';
  }

  Future<void> loadSavedProfile() async {
    if (SharedDemo.enabled) {
      if (SharedDemo.profile != null) {
        emit(
          AcademicProfileState.fromJson(
            SharedDemo.profile!,
          ).reconcileTermCourses(),
        );
      }
      return;
    }
    final key = _storageKey;
    // Local copy first: first-year profiles may exist only locally (the
    // server profile RPC rejects course-less first-years), and a
    // returning student must not refill setup after sign-out/in.
    AcademicProfileState? local;
    if (key != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final saved = prefs.getString(key);
        if (saved != null) {
          local = AcademicProfileState.fromJson(
            jsonDecode(saved) as Map<String, dynamic>,
          );
        }
      } catch (error, stack) {
        AppLogger.error('profile.loadLocal', error, stack);
      }
    }
    final client = SupabaseConfig.client;
    final user = client?.auth.currentUser;
    if (!SupabaseConfig.demo && user != null && client != null) {
      try {
        final row = await client
            .from('academic_profiles')
            .select('profile')
            .eq('owner', user.id)
            .maybeSingle();
        if (client.auth.currentUser?.id != user.id) return;
        final profile = row?['profile'];
        var merged = profile == null
            ? (local ??
                  AcademicProfileState(
                    studentName:
                        user.userMetadata?['full_name'] as String? ?? '',
                  ))
            : AcademicProfileState.fromJson(
                Map<String, dynamic>.from(profile),
              );
        // Admin-registered courses live on student_records; merge them
        // (and the review status) so the student actually sees them.
        try {
          final record = await client
              .from('student_records')
              .select()
              .eq('owner', user.id)
              .maybeSingle();
          if (record != null) {
            final courses = (record['courses'] as List? ?? const [])
                .map((e) => e.toString())
                .where((e) => e.isNotEmpty)
                .toSet();
            var status = merged.registrationStatus;
            var decisions = merged.courseDecisions;
            var rejReason = merged.rejectionReason;
            try {
              final review = await client
                  .from('student_reviews')
                  .select()
                  .eq('owner', user.id)
                  .maybeSingle();
              if (review?['status'] != null) {
                status = RegistrationPolicy.statusFromText(review!['status']);
              }
              if (review?['course_decisions'] is Map) {
                decisions = (review!['course_decisions'] as Map).map(
                  (k, v) => MapEntry(
                    k.toString(),
                    v is Map
                        ? Map<String, dynamic>.from(v)
                        : <String, dynamic>{},
                  ),
                );
              }
              final rReason =
                  review?['rejection_reason'] ?? review?['revision_reason'];
              if (rReason != null && rReason.toString().trim().isNotEmpty) {
                rejReason = rReason.toString().trim();
              }
            } catch (_) {}
            merged = merged.copyWith(
              studentName: merged.studentName.isNotEmpty
                  ? merged.studentName
                  : record['name']?.toString() ?? '',
              studentId: merged.studentId.isNotEmpty
                  ? merged.studentId
                  : record['id']?.toString() ?? '',
              hasCompletedSetup: true,
              currentTermCourseCodes: courses.isNotEmpty
                  ? courses
                  : merged.currentTermCourseCodes,
              registrationStatus: courses.isNotEmpty &&
                      status == RegistrationStatus.draft
                  ? (merged.isFirstYear
                        ? RegistrationStatus.approved
                        : RegistrationStatus.pendingAdviser)
                  : status,
              courseDecisions: decisions,
              rejectionReason: rejReason,
            );
          }
        } catch (error, stack) {
          AppLogger.warning('profile.loadRecord', error, stack);
        }
        if (local != null && local.hasCompletedSetup) {
          merged = merged.copyWith(hasCompletedSetup: true);
        }
        emit(merged.reconcileTermCourses());
        return;
      } catch (error, stack) {
        AppLogger.warning('profile.loadRemote', error, stack);
        if (client.auth.currentUser?.id != user.id) return;
      }
    }
    if (local != null && _storageKey == key) {
      emit(local.reconcileTermCourses());
    }
  }

  void _persistState(AcademicProfileState profile) {
    final key = _storageKey;
    if (key == null) return;
    SharedPreferences.getInstance()
        .then((prefs) async {
          await prefs.setString(key, jsonEncode(profile.toJson()));
        })
        .catchError((Object error, StackTrace stack) {
          AppLogger.error('profile.persist', error, stack);
        });
  }

  @override
  void onChange(Change<AcademicProfileState> change) {
    super.onChange(change);
    _persistState(change.nextState);
  }

  void resetProfile() {
    // Clear in-memory state on sign-out, but keep the per-account saved
    // profile so signing back in goes straight home without refilling.
    emit(const AcademicProfileState());
  }

  Future<void> completeSetup() async {
    if (!SupabaseConfig.demo &&
        SupabaseConfig.client?.auth.currentUser == null) {
      throw const FormatException(
        'Sign in before saving your academic profile.',
      );
    }
    if (state.isRegistrationLocked) {
      throw const FormatException(
        'Registration is locked and cannot be resubmitted.',
      );
    }
    // First-year students complete their profile with no courses; Advisor
    // registers their term courses and approves them immediately. From year
    // two, submitting sends the registration to the Advisor as pending.
    final pendingDecisions = state.isFirstYear
        ? const <String, Map<String, dynamic>>{}
        : {
            for (final code in state.currentTermCourseCodes)
              code: const <String, dynamic>{'status': 'pending_adviser'},
          };
    final next = state.copyWith(
      hasCompletedSetup: true,
      currentTermCourseCodes: state.isFirstYear
          ? const {}
          : state.currentTermCourseCodes,
      registrationStatus: state.isFirstYear
          ? RegistrationStatus.draft
          : RegistrationStatus.pendingAdviser,
      courseDecisions: pendingDecisions,
      clearRejectionReason: true,
    );
    if (next.studentName.isEmpty || next.studentId.isEmpty) {
      throw const FormatException('Enter your name and student ID.');
    }
    if (!next.isFirstYear) {
      if (next.currentTermCourseCodes.isEmpty) {
        throw const FormatException('Select your term courses.');
      }
      if (next.currentTermCredits >
              (next.isGraduating ? next.graduationLimit : next.regularLimit) ||
          (next.isUnderloaded && !next.isGraduating)) {
        throw const FormatException(
          'راجع حدود الساعات وخيار فصل التخرج قبل التسجيل.',
        );
      }
      final allowed = next.eligibleTermCourses.map((c) => c.code).toSet();
      if (!allowed.containsAll(next.currentTermCourseCodes)) {
        throw const FormatException(
          'Select only eligible courses for your year, term and major.',
        );
      }
      for (final course in AcademixCoursesCatalog.allCourses.where(
        (c) => next.currentTermCourseCodes.contains(c.code),
      )) {
        for (final required in course.prerequisites) {
          if (!next.passedCoursesWithGrades.containsKey(required) ||
              next.passedCoursesWithGrades[required] == 'F') {
            throw FormatException('Missing prerequisite: $required');
          }
        }
      }
    }
    if (SharedDemo.enabled) {
      await SharedDemo.request('submit', {
        'profile': next.toJson(),
        'gpa': next.cumulativeGpa,
      });
      SharedDemo.profile = next.toJson();
    }
    final client = SupabaseConfig.client;
    final user = client?.auth.currentUser;
    if (!SupabaseConfig.demo) {
      if (client == null || user == null) {
        throw StateError('Sign in again to save your registration.');
      }
      if (next.isFirstYear) {
        try {
          await client.rpc(
            'submit_profile',
            params: {
              'payload': next.toJson(),
              'grade_average': next.cumulativeGpa,
            },
          );
        } catch (error, stack) {
          final record = {
            'owner': user.id,
            'id': next.studentId,
            'name': next.studentName,
            'email': user.email ?? '',
            'major': next.majorDepartment,
            'level': next.academicYear,
            'courses': <String>[],
            'gpa': next.cumulativeGpa,
          };
          try {
            await client.from('student_records').upsert(record);
          } catch (_) {
            try {
              await client
                  .from('student_records')
                  .update(record)
                  .eq('owner', user.id);
            } catch (_) {
              AppLogger.warning('profile.firstYearRecord', error, stack);
            }
          }
        }
      } else {
        try {
          await client.rpc(
            'submit_profile',
            params: {
              'payload': next.toJson(),
              'grade_average': next.cumulativeGpa,
            },
          );
        } on PostgrestException catch (e) {
          if (e.code == '23505') {
            throw const FormatException(
              'كود الطالب ده مسجل قبل كده. راجع الكود وحاول مرة أخرى. '
              '(This student ID is already registered.)',
            );
          }
          throw FormatException(
            'تعذّر حفظ التسجيل على الخادم. راجع بياناتك وحاول مرة أخرى. '
            '(Could not save your registration. Please review and retry.)',
          );
        }
      }
    }
    emit(next);
    _persistState(next);
  }

  /// Year 2+ student cancels a pending/rejected registration before approval.
  Future<void> cancelPendingRegistration() async {
    if (state.isFirstYear || state.isRegistrationLocked) {
      throw StateError('Cannot cancel this registration.');
    }
    final next = state.copyWith(
      currentTermCourseCodes: const {},
      registrationStatus: RegistrationStatus.draft,
      courseDecisions: const {},
      clearRejectionReason: true,
    );
    if (!SupabaseConfig.demo &&
        SupabaseConfig.client?.auth.currentUser != null) {
      final client = SupabaseConfig.client!;
      try {
        await client.rpc(
          'submit_profile',
          params: {
            'payload': next.toJson(),
            'grade_average': next.cumulativeGpa,
          },
        );
      } catch (error, stack) {
        AppLogger.warning('profile.cancelPending', error, stack);
      }
    }
    emit(next);
    _persistState(next);
  }

  void syncRemoteRegistrationState({
    RegistrationStatus? status,
    Set<String>? courses,
    String? advisorName,
    Map<String, Map<String, dynamic>>? courseDecisions,
    String? rejectionReason,
  }) {
    final nextStatus = status ?? state.registrationStatus;
    final nextCourses = courses ?? state.currentTermCourseCodes;
    final nextAdvisor = advisorName ?? state.academicAdvisor;
    final nextDecisions = courseDecisions ?? state.courseDecisions;
    final nextReason = rejectionReason ?? state.rejectionReason;
    if (nextStatus == state.registrationStatus &&
        nextCourses.length == state.currentTermCourseCodes.length &&
        nextCourses.containsAll(state.currentTermCourseCodes) &&
        nextAdvisor == state.academicAdvisor &&
        nextDecisions.toString() == state.courseDecisions.toString() &&
        nextReason == state.rejectionReason) {
      return;
    }
    final nextState = state.copyWith(
      registrationStatus: nextStatus,
      currentTermCourseCodes: nextCourses,
      academicAdvisor: nextAdvisor,
      courseDecisions: nextDecisions,
      rejectionReason: nextReason,
    );
    emit(nextState);
    _persistState(nextState);
  }

  void updateStudentName(String name) {
    emit(state.copyWith(studentName: name));
  }

  void updateStudentId(String id) {
    emit(state.copyWith(studentId: id));
  }

  void updateRegistrationBasics({required String name, required String id}) {
    emit(state.copyWith(studentName: name, studentId: id));
  }

  void updatePersonalInfo({
    required String name,
    required String id,
    required String year,
    required String advisor,
    String? major,
    String? minor,
    int? semesterNumber,
  }) {
    final clearsCourses =
        RegistrationPolicy.yearLevelFromText(year) <= 1 &&
        !state.isRegistrationLocked;
    emit(
      state
          .copyWith(
            studentName: name,
            studentId: id,
            academicYear: year,
            currentSemesterNumber: semesterNumber,
            academicAdvisor: advisor,
            majorDepartment: major,
            minorDepartment: minor,
            currentTermCourseCodes: clearsCourses
                ? const {}
                : state.currentTermCourseCodes,
          )
          .reconcileTermCourses(),
    );
  }

  void updateDepartmentAndAdvisor({
    required String major,
    required String minor,
    required String advisor,
  }) {
    emit(
      state
          .copyWith(
            majorDepartment: major,
            minorDepartment: minor,
            academicAdvisor: advisor,
          )
          .reconcileTermCourses(),
    );
  }

  void updateCurrentSemester(int semesterNumber) {
    emit(
      state
          .copyWith(currentSemesterNumber: semesterNumber)
          .reconcileTermCourses(),
    );
  }

  void togglePassedCourse(String courseCode, String grade) {
    final updated = Map<String, String>.from(state.passedCoursesWithGrades);
    if (updated.containsKey(courseCode)) {
      updated.remove(courseCode);
    } else {
      updated[courseCode] = grade;
    }
    emit(
      state.copyWith(passedCoursesWithGrades: updated).reconcileTermCourses(),
    );
  }

  void updateCourseGrade(String courseCode, String newGrade) {
    final updated = Map<String, String>.from(state.passedCoursesWithGrades);
    updated[courseCode] = newGrade;
    emit(
      state.copyWith(passedCoursesWithGrades: updated).reconcileTermCourses(),
    );
  }

  void toggleCurrentTermCourse(String courseCode) {
    if (!state.canSelfRegister) return;
    final updated = Set<String>.from(state.currentTermCourseCodes);
    if (updated.contains(courseCode)) {
      updated.remove(courseCode);
    } else {
      updated.add(courseCode);
    }
    emit(
      state.copyWith(currentTermCourseCodes: updated).reconcileTermCourses(),
    );
  }

  void setAllCurrentTermCourses(Iterable<String> courseCodes) {
    if (!state.canSelfRegister) return;
    emit(
      state
          .copyWith(currentTermCourseCodes: courseCodes.toSet())
          .reconcileTermCourses(),
    );
  }

  void clearCurrentTermCourses() {
    if (!state.canSelfRegister) return;
    emit(
      state.copyWith(currentTermCourseCodes: const {}).reconcileTermCourses(),
    );
  }

  void setGraduatingStatus(bool isGraduating) {
    emit(state.copyWith(isGraduating: isGraduating).reconcileTermCourses());
  }

  void markAllPreviousAsPassed(
    List<AcademicCourse> courses, {
    String defaultGrade = 'B+',
  }) {
    final updated = Map<String, String>.from(state.passedCoursesWithGrades);
    for (final c in courses) {
      if (updated[c.code] == 'F' || !updated.containsKey(c.code)) {
        updated[c.code] = defaultGrade;
      }
    }
    emit(
      state.copyWith(passedCoursesWithGrades: updated).reconcileTermCourses(),
    );
  }

  void markCourseAsFailed(String courseCode) {
    final updated = Map<String, String>.from(state.passedCoursesWithGrades);
    updated[courseCode] = 'F';
    emit(
      state.copyWith(passedCoursesWithGrades: updated).reconcileTermCourses(),
    );
  }

  void applyYearSemesterDefaults({
    required String year,
    required int semester,
    required String major,
  }) {
    // Locked registrations (pending/approved/admin-registered) are final
    // here; only an audited Admin override may change their courses.
    if (state.isRegistrationLocked) return;
    final yearNum = RegistrationPolicy.yearLevelFromText(year);

    // First-year defaults never self-select courses: Admin registers them.
    final currentCourses = yearNum <= 1
        ? const <AcademicCourse>[]
        : AcademixCoursesCatalog.getCoursesForSemester(
            year: yearNum,
            semester: semester,
            major: major,
            minor: state.minorDepartment,
          );

    emit(
      state
          .copyWith(
            academicYear: year,
            currentSemesterNumber: semester,
            majorDepartment: major,
            passedCoursesWithGrades: state.passedCoursesWithGrades,
            currentTermCourseCodes: currentCourses.map((c) => c.code).toSet(),
          )
          .reconcileTermCourses(),
    );
  }
}
