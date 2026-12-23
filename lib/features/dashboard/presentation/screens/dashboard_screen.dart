import 'dart:async';
import '../../../../core/admin/admin_overrides_service.dart';
import '../../../../core/services/shared_demo.dart';
import '../../../../shared/widgets/course_attendance_list.dart';
import '../../../../core/registration/registration_policy.dart';
import '../../../../core/services/university_database_service.dart';
import '../../../../core/services/notifications_service.dart';
import '../../../../core/services/transcript_pdf_service.dart';
import '../../../../shared/widgets/announcements_board.dart';
import '../../../../shared/widgets/office_hours_board.dart';
import 'package:flutter/material.dart';
import '../../../../core/config/supabase_config.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../academic_copilot/data/academic_copilot_data.dart';
import '../../../academic_copilot/presentation/widgets/assignment_breakdown_modal.dart';
import '../../../academic_copilot/presentation/widgets/drop_risk_rescue_modal.dart';
import '../../../academic_copilot/presentation/widgets/final_grade_calculator_modal.dart';
import '../../../academic_copilot/presentation/widgets/gpa_what_if_simulator_modal.dart';
import '../../../academic_copilot/presentation/widgets/lecture_quiz_ai_modal.dart';
import '../../../academic_copilot/presentation/widgets/prerequisite_gap_detector_modal.dart';
import '../../../academic_copilot/presentation/widgets/study_technique_modal.dart';
import '../../../academic_copilot/presentation/widgets/graduation_planner.dart';
import '../../../academic_copilot/presentation/widgets/ai_advising_chatbot_modal.dart';
import '../../../academic_copilot/presentation/widgets/course_success_predictor_modal.dart';
import '../../../academic_copilot/data/course_success_predictor_service.dart';
import '../widgets/weekly_timetable_modal.dart';
import '../widgets/course_warning_inbox.dart';
import '../widgets/academic_calendar_widget.dart';
import '../widgets/official_exam_schedule_modal.dart';
import '../../../timetable/data/official_exam_schedule.dart';
import '../widgets/academic_notifications_modal.dart';
import '../widgets/academic_petitions_modal.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class AcademicAnalyticsDashboardScreen extends StatefulWidget {
  const AcademicAnalyticsDashboardScreen({super.key});

  @override
  State<AcademicAnalyticsDashboardScreen> createState() =>
      _AcademicAnalyticsDashboardScreenState();
}

class _AcademicAnalyticsDashboardScreenState
    extends State<AcademicAnalyticsDashboardScreen> {
  int attended = 0;
  int totalLectures = 0;
  String review = '';
  Future<List<Map<String, dynamic>>> _history() async {
    final client = SupabaseConfig.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return <Map<String, dynamic>>[];
    }
    try {
      final res = await client
          .from('registration_events')
          .select('kind,occurred_at,course,reason')
          .eq('owner', user.id)
          .order('id', ascending: false);
      return (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }
  void _showHistory(bool ar) {
    final history = _history();
    showModalBottomSheet(context:context,builder:(ctx)=>SafeArea(child:FutureBuilder<List<Map<String,dynamic>>>(
      future:history,builder:(ctx,result){
        if(result.hasError) return ListTile(title:Text(ar?'تعذّر تحميل سجل الطلب':'Could not load registration history'));
        if(!result.hasData) return const Center(child:CircularProgressIndicator());
        if(result.data!.isEmpty) return ListTile(title:Text(ar?'لا توجد أحداث مسجلة بعد':'No recorded events yet'));
        const labels={'Submitted':'تم الإرسال','Resubmitted':'تمت إعادة الإرسال','Approved':'تم الاعتماد','Revision requested':'مطلوب تعديل'};
        return ListView(children:[for(final e in result.data!) ListTile(
          title:Text(ar ? labels[e['kind']] ?? e['kind'] : e['kind']),
          subtitle:Text([DateTime.parse(e['occurred_at']).toLocal().toString().split('.').first,e['course'],e['reason']].whereType<String>().join(' • ')))]);
      })));
  }
  String? revisionCourse, replacementCourse, revisionReason;
  RegistrationStatus? _registrationStatus;
  List<Map<String,dynamic>> courseAttendance=[];
  Timer? _refreshTimer;
  bool _loadingStatus=false;
  int _unreadNotifications = 0;

  @override
  void dispose() {
    _refreshTimer?.cancel();
    NotificationsService.notificationsNotifier.removeListener(_loadUnreadCount);
    super.dispose();
  }

  void _editRevision() {
    final course=revisionCourse;
    if(course==null) return;
    final uri=Uri(path:'/academic-setup',queryParameters:{'review':course,'replacement':?replacementCourse});
    context.push(uri.toString());
  }

  void _applyDecision(
    Map<String, dynamic>? decision, {
    RegistrationStatus? fallbackStatus,
  }) {
    final rawStatus = decision?['status']?.toString();
    final resolvedStatus = rawStatus != null && rawStatus.trim().isNotEmpty
        ? RegistrationPolicy.statusFromText(rawStatus)
        : (fallbackStatus ?? RegistrationStatus.pendingAdviser);
    _registrationStatus = resolvedStatus;
    final needsEdit = resolvedStatus == RegistrationStatus.revisionRequested ||
        resolvedStatus == RegistrationStatus.rejected;
    final revision = needsEdit ? decision : null;
    final reason = (revision?['rejection_reason'] ?? revision?['revision_reason']) as String?;
    revisionCourse=revision?['revision_course'] as String?;
    replacementCourse=revision?['replacement_course'] as String?;
    revisionReason=reason;
    final ar = mounted && Localizations.localeOf(context).languageCode == 'ar';
    final statusLabel = switch (resolvedStatus) {
      RegistrationStatus.approved => ar ? 'تم اعتماد التسجيل ✅' : 'Approved ✅',
      RegistrationStatus.adminRegistered =>
        ar ? 'مسجل بواسطة الإدارة 🔒' : 'Registered by Admin 🔒',
      RegistrationStatus.revisionRequested =>
        ar ? 'مطلوب تعديل التسجيل ⚠️' : 'Revision requested ⚠️',
      RegistrationStatus.rejected =>
        ar ? 'تم رفض التسجيل ❌' : 'Registration rejected ❌',
      RegistrationStatus.pendingAdviser =>
        ar ? 'قيد موافقة الادفيزور ⏳' : 'Pending advisor approval ⏳',
      RegistrationStatus.draft => ar ? 'مسودة' : 'Draft',
    };
    review=[
      statusLabel,
      revisionCourse,
      if(replacementCourse!=null)'→ $replacementCourse',
      reason,
      decision?['note']?.toString().trim().isNotEmpty == true ? decision!['note'].toString().trim() : null,
    ].whereType<String>().join(' • ');
  }
  @override
  void initState() {
    super.initState();
    _loadAcademicStatus();
    _loadUnreadCount();
    NotificationsService.notificationsNotifier.addListener(_loadUnreadCount);
    _refreshTimer=Timer.periodic(Duration(seconds: SharedDemo.enabled ? 5 : 60),(_)=>_loadAcademicStatus());
  }

  Future<void> _loadUnreadCount() async {
    final count = await NotificationsService.instance.getUnreadCount();
    if (mounted) {
      setState(() => _unreadNotifications = count);
    }
  }
  Future<void> _loadAcademicStatus() async {
    final client = SupabaseConfig.client;
    final user = client?.auth.currentUser;
    if(_loadingStatus) return;
    _loadingStatus=true;
    try {
      if(SupabaseConfig.demo) {
        final id=context.read<AcademicProfileCubit>().state.studentId;
        final students=await UniversityDatabaseService.instance.getAllStudents();
        final decision=students.where((s)=>s['id']==id).firstOrNull;
        if(mounted && decision!=null) {
          setState((){
          courseAttendance=List<Map<String,dynamic>>.from(decision['courseAttendance'] ?? []);
          attended=courseAttendance.fold<int>(0,(sum,r)=>sum+(r['attended'] as int));
          totalLectures=courseAttendance.fold<int>(0,(sum,r)=>sum+(r['held'] as int));
          _applyDecision(decision);
          });
        }
        return;
      }
      if(user==null) return;
      Map<String, dynamic>? row;
      List<Map<String, dynamic>> attendance = const [];
      try {
        row = await client!.from('attendance_totals').select().eq('owner',user.id).maybeSingle();
        attendance = await client.from('course_attendance').select().eq('owner',user.id).order('course');
      } catch (_) {}
      final decision = await client!.from('student_reviews').select().eq('owner',user.id).maybeSingle();
      final record = await client.from('student_records').select('courses').eq('owner',user.id).maybeSingle();
      final profRow = await client.from('academic_profiles').select('profile').eq('owner',user.id).maybeSingle();
      try {
        await AdminOverridesService.syncFromServer();
      } catch (_) {}
      try {
        await _loadUnreadCount();
      } catch (_) {}
      if (!mounted) return;
      final profMap = profRow?['profile'] as Map?;
      final recordCourses = (record?['courses'] as List?)
          ?.map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toSet();
      final profCourses = (profMap?['currentTermCourseCodes'] as List?)
          ?.map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toSet();
      final remoteCourses = (recordCourses != null && recordCourses.isNotEmpty)
          ? recordCourses
          : (profCourses != null && profCourses.isNotEmpty ? profCourses : null);
      final remoteStatus = decision?['status'] != null
          ? RegistrationPolicy.statusFromText(decision!['status'])
          : (remoteCourses != null && remoteCourses.isNotEmpty
              ? (RegistrationPolicy.yearLevelFromText(profMap?['academicYear'] ?? record?['level']) <= 1
                  ? RegistrationStatus.approved
                  : RegistrationStatus.pendingAdviser)
              : null);
      final remoteAdvisor = profMap?['academicAdvisor']?.toString();
      final rawDecisions = decision?['course_decisions'] ?? profMap?['courseDecisions'];
      Map<String, Map<String, dynamic>>? parsedDecisions;
      if (rawDecisions is Map) {
        parsedDecisions = rawDecisions.map(
          (k, v) => MapEntry(
            k.toString(),
            v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{},
          ),
        );
      }
      final remoteReason =
          (decision?['rejection_reason'] ?? decision?['revision_reason'] ?? profMap?['rejectionReason'])
              ?.toString();
      context.read<AcademicProfileCubit>().syncRemoteRegistrationState(
        status: remoteStatus,
        courses: remoteCourses,
        advisorName: remoteAdvisor,
        courseDecisions: parsedDecisions,
        rejectionReason: remoteReason,
      );
      setState(() {
        attended = row?['attended'] as int? ?? attendance.fold<int>(0,(n,r)=>n+(r['attended'] as int));
        totalLectures = row?['total'] as int? ?? attendance.fold<int>(0,(n,r)=>n+(r['held'] as int));
        courseAttendance=attendance;
        _applyDecision(decision, fallbackStatus: remoteStatus);
      });
    } catch (error) {
      if (mounted && review.isEmpty) setState(() => review = 'تعذر تحميل بيانات المتابعة');
    } finally { _loadingStatus=false; }
  }
  void _openCourseWarnings(bool ar) {
    final owner = SupabaseConfig.client?.auth.currentUser?.id ??
        context.read<AcademicProfileCubit>().state.studentId;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CourseWarningInbox(
      arabic: ar, loadPage: (offset, count) => loadStudentCourseWarnings(owner, offset, count),
    )));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return BlocBuilder<AcademicProfileCubit, AcademicProfileState>(
      builder: (context, profileState) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textPrimary = isDark ? AppColors.scaffoldBackground : AppColors.textMain;
        final textSecondary = isDark ? const Color(0xFFA89F91) : AppColors.textMuted;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            title: Row(
              children: [
                // Student Avatar
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primaryRoyalBlue, width: 2),
                    image: const DecorationImage(
                      image: AssetImage('assets/student_avatar.jpg'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.welcomeBackStudent,
                        style: TextStyle(
                          fontSize: 11,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        profileState.studentName.isNotEmpty
                            ? profileState.studentName
                            : (isArabic ? 'طالب مستجد' : 'New Student'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${profileState.degreeProgram.split('(').first.trim()} • ${profileState.academicYear.split('(').first.trim()}',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: isDark ? const Color(0xFF93C5FD) : AppColors.primaryRoyalBlue,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: isArabic ? 'طباعة السجل الأكاديمي PDF' : 'Export Transcript PDF',
                icon: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: AppColors.primaryRoyalBlue,
                ),
                onPressed: () => TranscriptPdfService.instance.printAndExportTranscript(
                  profileState: profileState,
                  isArabic: isArabic,
                ),
              ),
              IconButton(
                tooltip: isArabic ? 'مركز الإشعارات الأكاديمية' : 'Academic Notifications',
                icon: Badge.count(
                  count: _unreadNotifications,
                  isLabelVisible: _unreadNotifications > 0,
                  backgroundColor: AppColors.destructiveRed,
                  child: const Icon(
                    Icons.notifications_active_outlined,
                    color: AppColors.primaryRoyalBlue,
                  ),
                ),
                onPressed: () => AcademicNotificationsModal.show(context),
              ),
              if (SupabaseConfig.client?.auth.currentUser != null)
                IconButton(
                  tooltip: isArabic ? 'إنذارات المقررات' : 'Course warnings',
                  icon: const Icon(Icons.warning_amber_rounded, color: AppColors.destructiveRed),
                  onPressed: () => _openCourseWarnings(isArabic),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screenMarginHorizontal,
              vertical: 12.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Academic Key Metrics Section Title
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    s.academicKeyMetrics,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                ),

                // 2. Top Bento Row: Navy Progress Tile (flex 3) + Gold Nearest Exam Tile (flex 2)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildBentoCreditsTile(context, s, profileState, isArabic),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: _buildBentoNearestExamTile(context, profileState, isArabic),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 3. Full-width Registration / Advisor Status Tile
                _buildBentoStatusTile(context, profileState, isArabic),
                const SizedBox(height: 12),

                // 4. Enrolled Courses Bento Grid (immediately under status tile)
                _buildEnrolledCoursesCard(context, s, profileState, isArabic),
                const SizedBox(height: 14),

                // 4b. Published Announcements & Advisor Office Hours
                const AnnouncementsBoard(role: 'Student', compact: true),
                const SizedBox(height: 12),
                const OfficeHoursBoard(role: 'Student'),
                const SizedBox(height: 14),

                // 5. GPA & Attendance Row
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _buildGpaCard(context, s, profileState, isArabic),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildAttendanceCard(context, s, profileState, isArabic),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                OutlinedButton.icon(
                  icon: const Icon(Icons.school_outlined),
                  label: Text(isArabic ? 'فاضلي إيه عشان أتخرج؟' : 'What do I need to graduate?'),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => GraduationPlanner(profile: profileState))),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(onPressed:()=>_showHistory(isArabic),icon:const Icon(Icons.history),label:Text(isArabic?'سجل طلب التسجيل':'Registration history')),
                Builder(
                  builder: (context) {
                    final owner = SupabaseConfig.client?.auth.currentUser?.id ?? profileState.studentId;
                    if (owner.isEmpty) return const SizedBox.shrink();
                    return CourseWarningEntry(
                      key: ValueKey(owner),
                      owner: owner,
                      arabic: isArabic,
                      onOpen: () => _openCourseWarnings(isArabic),
                    );
                  },
                ),
                CourseAttendanceList(rows:courseAttendance,ar:isArabic),
                const SizedBox(height: 14),

                // 4. Semester-by-Semester GPA Progress (fl_chart)
                _buildGpaProgressionCard(s, profileState, isArabic),
                const SizedBox(height: 14),

                // 5. Subject Competency Mastery
                _buildCompetencyCard(s, profileState, isArabic),
                const SizedBox(height: 14),

                // 6. Course Nature Mastery Profile (Practical vs Quantitative vs Theoretical)
                _buildSubjectNatureAnalysisCard(s, profileState, isArabic),
                const SizedBox(height: 14),

                // Academic Calendar Deadlines Countdown
                AcademicCalendarWidget(
                  isArabic: isArabic,
                  onMilestoneTap: (index) {
                    if (index == 2) {
                      AcademicPetitionsModal.show(context, profileState);
                    } else {
                      WeeklyTimetableModal.show(context, profileState);
                    }
                  },
                ),

                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event_note_outlined),
                    label: Text(
                      isArabic
                          ? 'جدول الامتحانات الرسمي 2026/2027'
                          : 'Official exam schedule 2026/2027',
                    ),
                    onPressed: () => OfficialExamScheduleModal.show(
                      context,
                      profileState,
                      isArabic: isArabic,
                    ),
                  ),
                ),

                // 7. AI Academic Copilot Tools Suite
                _buildAiAcademicCopilotTools(context, s, profileState, isArabic),
                const SizedBox(height: 14),

                // 8. Smart AI Curricular Insight Banner
                _buildSmartAiInsightBanner(context, s, isArabic, profileState),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBentoCreditsTile(
    BuildContext context,
    AppStrings s,
    AcademicProfileState profileState,
    bool isArabic,
  ) {
    final completed = profileState.completedCredits;
    final total = profileState.graduationCreditHours;
    final ratio = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).round();
    final remaining = profileState.remainingCreditHours;
    final termLabel = profileState.isSummer
        ? (isArabic ? 'الفصل الصيفي' : 'Summer term')
        : (profileState.currentSemesterNumber == 1
            ? s.semester1Label
            : s.semester2Label);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/academic-setup'),
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [AppColors.primaryRoyalBlue, AppColors.primaryNavyDeep],
            ),
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            boxShadow: AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  termLabel,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isArabic
                    ? 'الساعات المنجزة من الخطة الدراسية'
                    : 'Completed credit hours',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 68,
                    height: 68,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: CircularProgressIndicator(
                            value: ratio,
                            strokeWidth: 8,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.bentoGoldLight,
                            ),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$percent%',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$completed/$total',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFDBEAFE),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'متبقي $remaining ساعة' : '$remaining hours remaining',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFE0E7FF),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                isArabic ? 'تعديل الخطة' : 'Edit plan',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.bentoGoldLight,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              isArabic
                                  ? Icons.arrow_back_ios_new_rounded
                                  : Icons.arrow_forward_ios_rounded,
                              size: 10,
                              color: AppColors.bentoGoldLight,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBentoNearestExamTile(
    BuildContext context,
    AcademicProfileState profileState,
    bool isArabic,
  ) {
    final enrolledCodes = profileState.approvedTermCourseCodes;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final matchedByNormalizedName = <String, AcademicCourse>{};
    for (final code in enrolledCodes) {
      final course = AcademixCoursesCatalog.allCourses
          .where((c) => c.code == code)
          .firstOrNull;
      if (course != null) {
        final key = course.nameEn
            .trim()
            .toLowerCase()
            .replaceAll(RegExp(r'\s+'), ' ');
        matchedByNormalizedName[key] = course;
      }
    }

    OfficialExam? nearestExam;
    AcademicCourse? nearestCourse;
    final upcoming = OfficialExamSchedule.exams.where((exam) {
      final examDay = DateTime(exam.date.year, exam.date.month, exam.date.day);
      if (examDay.isBefore(today)) return false;
      return matchedByNormalizedName.containsKey(exam.normalizedName);
    }).toList()
      ..sort((a, b) {
        final cmp = a.date.compareTo(b.date);
        return cmp != 0 ? cmp : a.session.compareTo(b.session);
      });

    if (upcoming.isNotEmpty) {
      nearestExam = upcoming.first;
      nearestCourse = matchedByNormalizedName[nearestExam.normalizedName];
    }

    String countdownText = '';
    String dateText = '';
    if (nearestExam != null) {
      final examDay = DateTime(
        nearestExam.date.year,
        nearestExam.date.month,
        nearestExam.date.day,
      );
      final diffDays = examDay.difference(today).inDays;
      countdownText = diffDays == 0
          ? (isArabic ? 'اليوم' : 'Today')
          : diffDays == 1
              ? (isArabic ? 'غدًا' : 'Tomorrow')
              : (isArabic ? 'بعد $diffDays يوم' : 'in $diffDays days');
      final d = nearestExam.date;
      dateText =
          '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => OfficialExamScheduleModal.show(
          context,
          profileState,
          isArabic: isArabic,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [AppColors.bentoGoldLight, AppColors.bentoGoldDeep],
            ),
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            boxShadow: AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: AppColors.textOnGold,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      isArabic ? 'أقرب امتحان' : 'Nearest exam',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textOnGold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (nearestExam == null)
                Expanded(
                  child: Center(
                    child: Text(
                      isArabic
                          ? 'لا يوجد امتحان قادم لموادك المسجلة'
                          : 'No upcoming exam for your enrolled courses',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textOnGold,
                        height: 1.35,
                      ),
                    ),
                  ),
                )
              else ...[
                Text(
                  nearestCourse?.localizedName(isArabic) ?? nearestExam.courseName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textOnGold,
                    height: 1.25,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  '$dateText • ${nearestExam.timeRange}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textOnGold.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.textOnGold,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                  ),
                  child: Text(
                    countdownText,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.bentoGoldLight,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBentoStatusTile(
    BuildContext context,
    AcademicProfileState profileState,
    bool isArabic,
  ) {
    final status = _registrationStatus ?? profileState.registrationStatus;
    final List<Color> gradientColors;
    final Color fgColor;

    switch (status) {
      case RegistrationStatus.approved:
      case RegistrationStatus.adminRegistered:
        gradientColors = const [AppColors.accentTeal, AppColors.accentTealDark];
        fgColor = Colors.white;
      case RegistrationStatus.revisionRequested:
      case RegistrationStatus.rejected:
        gradientColors = const [AppColors.destructiveRed, Color(0xFFB91C1C)];
        fgColor = Colors.white;
      case RegistrationStatus.pendingAdviser:
      case RegistrationStatus.draft:
        gradientColors = const [AppColors.warningAmber, Color(0xFFD97706)];
        fgColor = AppColors.textOnGold;
    }

    final bodyText = review.isNotEmpty
        ? review
        : (isArabic ? 'قيد موافقة الادفيزور ⏳' : 'Pending advisor approval ⏳');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                status == RegistrationStatus.revisionRequested
                    ? Icons.warning_amber_rounded
                    : (status == RegistrationStatus.approved ||
                            status == RegistrationStatus.adminRegistered
                        ? Icons.verified_rounded
                        : Icons.hourglass_top_rounded),
                color: fgColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isArabic
                      ? 'قرار المرشد / حالة التسجيل'
                      : 'Advisor decision / registration status',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: fgColor,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.refresh, color: fgColor, size: 20),
                tooltip: isArabic ? 'تحديث الحالة' : 'Refresh status',
                onPressed: _loadAcademicStatus,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            bodyText,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: fgColor.withValues(alpha: 0.95),
              height: 1.35,
            ),
          ),
          if (revisionCourse != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFB91C1C),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusButton),
                  ),
                ),
                onPressed: _editRevision,
                icon: const Icon(Icons.edit, size: 16),
                label: Text(
                  isArabic
                      ? 'تعديل التسجيل وإعادة إرساله'
                      : 'Edit and resubmit registration',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGpaCard(BuildContext context, AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? Theme.of(context).cardColor : AppColors.surfaceWhite;
    final cardBorder = isDark ? Theme.of(context).dividerColor : AppColors.borderSubtle;
    final textPrimary = isDark ? AppColors.scaffoldBackground : AppColors.textMain;
    final textSecondary = isDark ? const Color(0xFFA89F91) : AppColors.textMuted;
    final isPassing = profileState.cumulativeGpa >= 2.0;
    final standingLabel = profileState.cumulativeGpa >= 3.6
        ? s.deansHonorList
        : PassedCourseRecord.standingFromGpa(profileState.cumulativeGpa, isArabic);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => GpaWhatIfSimulatorModal.show(context),
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            border: Border.all(color: cardBorder),
            boxShadow: AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      s.cumulativeGpa,
                      style: TextStyle(fontSize: 11, color: textSecondary, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.accentTealLight,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                    ),
                    child: Text(
                      '${profileState.passedCoursesWithGrades.length} ${isArabic ? 'مادة' : 'courses'}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentTeal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '${profileState.cumulativeGpa} ',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: textPrimary,
                      ),
                    ),
                    TextSpan(
                      text: '/ 4.0',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isPassing ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: isPassing ? const Color(0xFFBBF7D0) : const Color(0xFFFCA5A5)),
                      ),
                      child: Text(
                        standingLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isPassing ? const Color(0xFF166534) : AppColors.destructiveRed,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const Icon(Icons.touch_app_outlined, size: 14, color: AppColors.primaryRoyalBlue),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceCard(BuildContext context, AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? Theme.of(context).cardColor : AppColors.surfaceWhite;
    final cardBorder = isDark ? Theme.of(context).dividerColor : AppColors.borderSubtle;
    final textPrimary = isDark ? AppColors.scaffoldBackground : AppColors.textMain;
    final textSecondary = isDark ? const Color(0xFFA89F91) : AppColors.textMuted;
    final hasEnrolled = totalLectures > 0;
    final attendanceRatio = hasEnrolled ? attended / totalLectures : 0.0;
    final attendancePct = hasEnrolled ? '${(attendanceRatio * 100).round()}%' : '—';
    final statusText = isArabic ? 'سجل الحضور' : 'Attendance record';
    final subText = hasEnrolled ? '$attended / $totalLectures' : (isArabic ? 'لم يُسجّل حضور بعد' : 'No attendance recorded');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: cardBorder),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Row(
        children: [
          // Circular Progress Indicator
          SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: attendanceRatio,
                  strokeWidth: 5.5,
                  backgroundColor: isDark ? const Color(0xFF352D23) : AppColors.surfaceSecondary,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    hasEnrolled ? AppColors.accentTeal : AppColors.textLight,
                  ),
                  strokeCap: StrokeCap.round,
                ),
                Text(
                  attendancePct,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: hasEnrolled ? textPrimary : textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  s.attendanceRate,
                  style: TextStyle(
                    fontSize: 11,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: hasEnrolled ? const Color(0xFF0F766E) : textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subText,
                  style: TextStyle(
                    fontSize: 10,
                    color: textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGpaProgressionCard(AppStrings s, AcademicProfileState profileState, bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  s.gpaProgressTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flag_outlined, size: 12, color: Color(0xFFD97706)),
                    const SizedBox(width: 4),
                    Text(
                      s.targetGpa,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            s.gpaTrajectorySubtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),

          if (profileState.passedCoursesWithGrades.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.show_chart, color: AppColors.textLight, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isArabic
                          ? 'سجل الفصول السابقة فارغ حالياً. سيبدأ رسم منحنى تطور معدلك التراكمي (GPA Trajectory) فصلاً بفصل مع رصد نتائجك.'
                          : 'No completed terms recorded yet. Your GPA trajectory chart will plot automatically here as you complete terms.',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.35),
                    ),
                  ),
                ],
              ),
            )
          else
            Builder(
              builder: (context) {
                // Compute real term-by-term cumulative GPA from passed courses
                final terms = <(String, double)>[];
                double cumPts = 0;
                int cumCreds = 0;
                for (var y = 1; y <= 4; y++) {
                  for (var sem = 1; sem <= 2; sem++) {
                    final termCourses = AcademixCoursesCatalog.getCoursesForSemester(
                      year: y,
                      semester: sem,
                      major: profileState.majorDepartment,
                      minor: profileState.minorDepartment,
                    );
                    var hasAny = false;
                    for (final c in termCourses) {
                      final grade = profileState.passedCoursesWithGrades[c.code];
                      if (grade != null) {
                        hasAny = true;
                        cumPts += PassedCourseRecord(course: c, grade: grade).gradePoints * c.credits;
                        cumCreds += c.credits;
                      }
                    }
                    if (hasAny && cumCreds > 0) {
                      terms.add(('Y${y}S$sem', double.parse((cumPts / cumCreds).toStringAsFixed(2))));
                    }
                  }
                }
                if (terms.isEmpty) {
                  terms.add((isArabic ? 'الحالي' : 'Now', profileState.cumulativeGpa));
                }
                final spots = [
                  for (var i = 0; i < terms.length; i++)
                    FlSpot(i.toDouble(), terms[i].$2.clamp(0.0, 4.0)),
                ];
                final minVal = terms.map((e) => e.$2).reduce((a, b) => a < b ? a : b);
                final maxVal = terms.map((e) => e.$2).reduce((a, b) => a > b ? a : b);
                return SizedBox(
                  height: 110,
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            reservedSize: 22,
                            getTitlesWidget: (value, meta) {
                              final idx = value.toInt();
                              if (idx < 0 || idx >= terms.length || value != idx.toDouble()) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  '${terms[idx].$1} (${terms[idx].$2})',
                                  style: const TextStyle(
                                    color: AppColors.textLight,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 9.5,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: terms.length > 1 ? (terms.length - 1).toDouble() : 1,
                      minY: (minVal - 0.5).clamp(0.0, 3.5),
                      maxY: (maxVal + 0.4).clamp(1.0, 4.0),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: spots.length > 2,
                          curveSmoothness: 0.35,
                          color: AppColors.accentTeal,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              return FlDotCirclePainter(
                                radius: 4,
                                color: Colors.white,
                                strokeWidth: 2.5,
                                strokeColor: AppColors.accentTeal,
                              );
                            },
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.accentTeal.withValues(alpha: 0.35),
                                AppColors.accentTeal.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCompetencyCard(AppStrings s, AcademicProfileState profileState, bool isArabic) {
    // Generate dynamic competencies from actual passed courses if available
    final List<Map<String, dynamic>> competencies = [];

    if (profileState.passedCoursesWithGrades.isNotEmpty) {
      for (final entry in profileState.passedCoursesWithGrades.entries) {
        if (entry.value == 'F') continue;
        final course = AcademixCoursesCatalog.allCourses.firstWhere(
          (c) => c.code == entry.key,
          orElse: () => AcademicCourse(code: entry.key, nameEn: entry.key, nameAr: entry.key, credits: 3, category: 'College'),
        );
        final record = PassedCourseRecord(course: course, grade: entry.value);
        final pct = (record.gradePoints / 4.0 * 100).toInt();
        competencies.add({
          'name': course.localizedName(isArabic),
          'grade': '$pct% (${entry.value})',
          'value': record.gradePoints / 4.0,
          'color': record.gradePoints >= 3.5
              ? AppColors.emeraldGreen
              : (record.gradePoints >= 2.5 ? AppColors.primaryBlueLight : AppColors.warningAmber),
        });
        if (competencies.length >= 3) break;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  s.subjectCompetency,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  s.aiEvaluated,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlueLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (profileState.passedCoursesWithGrades.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isArabic
                    ? 'لا توجد مقررات مكتملة بعد. ستظهر كفاياتك ومستواك في المواد المجتازة هنا فور رصد درجاتك.'
                    : 'No completed courses recorded yet. Acquired competencies will appear here as you pass courses.',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
            )
          else
            ...competencies.map((comp) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            comp['name'] as String,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMain,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          comp['grade'] as String,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: comp['color'] as Color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: comp['value'] as double,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceSecondary,
                        valueColor: AlwaysStoppedAnimation<Color>(comp['color'] as Color),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  backgroundColor: const Color(0xFFEFF6FF),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.primaryRoyalBlue),
                label: Text(
                  isArabic ? 'الجدول الدراسي الأسبوعي ومواعيد الامتحانات 📅' : 'Weekly Timetable & Exam Dates 📅',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                ),
                onPressed: () => WeeklyTimetableModal.show(context, profileState),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEnrolledCoursesCard(BuildContext context, AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? Theme.of(context).cardColor : AppColors.surfaceWhite;
    final cardBorder = isDark ? Theme.of(context).dividerColor : AppColors.borderSubtle;
    final textPrimary = isDark ? AppColors.scaffoldBackground : AppColors.textMain;
    final textSecondary = isDark ? const Color(0xFFA89F91) : AppColors.textMuted;
    final failedCodes = profileState.getFailedOrUnpassedCourses().map((c) => c.code).toSet();
    final enrolledCodes = profileState.approvedTermCourseCodes.toList();
    final pendingCodes = profileState.pendingTermCourseCodes.toList()..sort();
    final rejectedCodes = profileState.rejectedTermCourseCodes.toList()..sort();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: cardBorder),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isArabic
                      ? 'مقرراتك المسجلة هذا الترم (${enrolledCodes.length} مقررات)'
                      : 'Enrolled Courses (${enrolledCodes.length} Courses)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: profileState.isCreditLoadNormal ? const Color(0xFFEFF6FF) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                  border: Border.all(
                    color: profileState.isCreditLoadNormal ? const Color(0xFFBFDBFE) : const Color(0xFFFECACA),
                  ),
                ),
                child: Text(
                  '${profileState.approvedTermCredits} Cr',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: profileState.isCreditLoadNormal ? AppColors.primaryRoyalBlue : AppColors.destructiveRed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (enrolledCodes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Center(
                child: Column(
                  children: [
                    Text(
                      profileState.isFirstYear
                          ? (isArabic
                              ? 'في الفرقة الأولى يقوم المرشد الأكاديمي (Advisor) بتسجيل مقرراتك. اضغط تحديث بعد التسجيل.'
                              : 'In first year, your Academic Advisor registers your courses for you. Tap refresh after registration.')
                          : (pendingCodes.isNotEmpty
                              ? (isArabic
                                  ? 'مقرراتك قيد موافقة الادفيزور ولن تُحتسب كمسجلة رسمياً حتى يتم اعتمادها.'
                                  : 'Your courses are pending advisor approval and are not counted as enrolled until approved.')
                              : (isArabic
                                  ? 'لم يتم اعتماد أي مواد لهذا الترم بعد.'
                                  : 'No approved courses enrolled yet.')),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    if (!profileState.isFirstYear && pendingCodes.isEmpty) ...[
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () => context.push('/academic-setup'),
                        icon: const Icon(Icons.app_registration, size: 16),
                        label: Text(
                          isArabic ? 'ابدأ إعداد المواد والفرقة الدراسية' : 'Start Academic Setup',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryRoyalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.35,
              children: enrolledCodes.map((code) {
                final course = AcademixCoursesCatalog.allCourses.firstWhere(
                  (c) => c.code == code,
                  orElse: () => AcademicCourse(code: code, nameEn: code, nameAr: code, credits: 3, category: 'College'),
                );
                final isRetake = failedCodes.contains(code);
                final tileBg = isRetake
                    ? (isDark ? const Color(0xFF332611) : const Color(0xFFFFFBEB))
                    : (isDark ? const Color(0xFF28221A) : AppColors.surfaceWhite);
                final tileBorder = isRetake
                    ? (isDark ? AppColors.warningAmber : const Color(0xFFFDE68A))
                    : cardBorder;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showCourseQuickActionModal(context, course, isArabic),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tileBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tileBorder),
                        boxShadow: isDark ? null : AppDimensions.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isRetake ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    course.code,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isRetake ? const Color(0xFFD97706) : AppColors.primaryRoyalBlue,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: () => CourseSuccessPredictorModal.show(
                                  context,
                                  profileState: profileState,
                                  initialCourseCode: course.code,
                                ),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.auto_awesome, size: 9, color: AppColors.primaryRoyalBlue),
                                      const SizedBox(width: 2),
                                      Text(
                                        '${CourseSuccessPredictorService.instance.predict(courseCode: course.code, profile: profileState, isArabic: isArabic).probabilityPercent}%',
                                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            course.localizedName(isArabic),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${course.credits} Cr • ${course.department}',
                                  style: TextStyle(fontSize: 9.5, color: textSecondary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isRetake)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.destructiveRed,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    isArabic ? 'إعادة' : 'Retake',
                                    style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: isDark ? const Color(0xFF3B82F6) : const Color(0xFFBFDBFE)),
                  backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: Icon(Icons.calendar_month_rounded, size: 18, color: isDark ? const Color(0xFF93C5FD) : AppColors.primaryRoyalBlue),
                label: Text(
                  isArabic ? 'الجدول الدراسي الأسبوعي ومواعيد الامتحانات 📅' : 'Weekly Timetable & Exam Dates 📅',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFF93C5FD) : AppColors.primaryRoyalBlue),
                ),
                onPressed: () => WeeklyTimetableModal.show(context, profileState),
              ),
            ),
          if (pendingCodes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2B2112) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.hourglass_top_rounded, size: 16, color: Color(0xFFD97706)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'مقررات قيد الموافقة (${pendingCodes.length})'
                              : 'Pending Advisor Approval (${pendingCodes.length})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final code in pendingCodes)
                    Builder(builder: (_) {
                      final c = AcademixCoursesCatalog.allCourses.where((x) => x.code == code).firstOrNull;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                c == null ? code : '$code • ${c.localizedName(isArabic)} (${c.credits} Cr)',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF78350F)),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isArabic ? 'قيد الموافقة' : 'Pending',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  if (profileState.canSelfRegister) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.push('/academic-setup'),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: Text(isArabic ? 'تعديل الطلب' : 'Edit', style: const TextStyle(fontSize: 11.5)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(foregroundColor: AppColors.destructiveRed),
                            onPressed: () async {
                              final cubit = context.read<AcademicProfileCubit>();
                              await cubit.cancelPendingRegistration();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isArabic ? 'تم إلغاء طلب التسجيل المعلق' : 'Pending registration cancelled'),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.cancel_outlined, size: 15),
                            label: Text(isArabic ? 'إلغاء الطلب' : 'Cancel', style: const TextStyle(fontSize: 11.5)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (rejectedCodes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2D1618) : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cancel_rounded, size: 16, color: AppColors.destructiveRed),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'مقررات مرفوضة (${rejectedCodes.length})'
                              : 'Rejected Courses (${rejectedCodes.length})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF991B1B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final code in rejectedCodes)
                    Builder(builder: (_) {
                      final c = AcademixCoursesCatalog.allCourses.where((x) => x.code == code).firstOrNull;
                      final reason = profileState.courseRejectionReason(code);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c == null ? code : '$code • ${c.localizedName(isArabic)} (${c.credits} Cr)',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF991B1B)),
                            ),
                            if (reason != null && reason.isNotEmpty)
                              Text(
                                isArabic ? 'السبب: $reason' : 'Reason: $reason',
                                style: const TextStyle(fontSize: 11, color: Color(0xFFB91C1C)),
                              ),
                          ],
                        ),
                      );
                    }),
                  if (profileState.canSelfRegister) ...[
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/academic-setup'),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: Text(
                          isArabic ? 'تعديل وإعادة الإرسال للمرشد' : 'Edit & Resubmit',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showCourseQuickActionModal(BuildContext context, AcademicCourse course, bool isArabic) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
        ),
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Text(
                      course.code,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      course.localizedName(isArabic),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${course.credits} ${isArabic ? "ساعات معتمدة" : "Credits"} • قسم ${course.department} • مقرر ${course.category}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),

              Text(
                isArabic ? 'أدوات الذكاء الاصطناعي السريعة لهذا المقرر:' : 'AI Copilot Quick Actions:',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primaryNavyDeep),
              ),
              const SizedBox(height: 10),

              // Tool 1: Quiz AI
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFCCFBF1), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.quiz_outlined, color: Color(0xFF0D9488), size: 20),
                ),
                title: Text(isArabic ? 'اختبار سريع مولد بالذكاء الاصطناعي (Quiz AI)' : 'Generate 10-Question Quiz'),
                subtitle: Text(isArabic ? 'تدريب فوري مع شرح الإجابات النموذجية' : 'Instant practice test with rationale', style: const TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () {
                  Navigator.pop(ctx);
                  LectureQuizAiModal.show(context, courseCode: course.code, courseName: course.localizedName(isArabic));
                },
              ),
              const Divider(height: 1),

              // Tool 2: Grade Predictor
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.calculate_outlined, color: Color(0xFF2563EB), size: 20),
                ),
                title: Text(isArabic ? 'حساب الدرجة المطلوبة في الفاينال' : 'Final Exam Grade Calculator'),
                subtitle: Text(isArabic ? 'احسب درجاتك لتضمن امتياز A أو جيد جداً' : 'Calculate marks to secure your target grade', style: const TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () {
                  Navigator.pop(ctx);
                  FinalGradeCalculatorModal.show(context, courseCode: course.code, courseName: course.localizedName(isArabic));
                },
              ),
              const Divider(height: 1),

              // Tool 3: Study Technique
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.psychology_outlined, color: Color(0xFF059669), size: 20),
                ),
                title: Text(isArabic ? 'استراتيجية وطريقة مذاكرة هذا المقرر' : 'Study Strategy & Technique'),
                subtitle: Text(isArabic ? 'أفضل تكنيك مناسب لطبيعة المادة (عملي/نظري)' : 'Optimal technique for this subject nature', style: const TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () {
                  Navigator.pop(ctx);
                  StudyTechniqueModal.show(context);
                },
              ),
              const Divider(height: 1),

              // Tool 4: Prerequisite Gap
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFF3E8FF), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.linear_scale_rounded, color: Color(0xFF9333EA), size: 20),
                ),
                title: Text(isArabic ? 'فحص المتطلبات السابقة والفجوات' : 'Prerequisite Gap Analysis'),
                subtitle: Text(isArabic ? 'تأكد من إتقان المفاهيم القبلية لتفادي التعثر' : 'Verify prerequisite foundational concepts', style: const TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () {
                  Navigator.pop(ctx);
                  PrerequisiteGapDetectorModal.show(context, currentCourseCode: course.code, currentCourseName: course.localizedName(isArabic));
                },
              ),
              const SizedBox(height: 14),

              SizedBox(
                height: 42,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(isArabic ? 'إغلاق' : 'Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmartAiInsightBanner(
    BuildContext context,
    AppStrings s,
    bool isArabic,
    AcademicProfileState profileState,
  ) {
    final failedCourses = profileState.getFailedOrUnpassedCourses();
    final hasFailed = failedCourses.isNotEmpty;
    final failedListText = failedCourses.take(3).map((c) => c.code).join(', ');
    final isNewStudent = profileState.passedCoursesWithGrades.isEmpty && profileState.currentTermCourseCodes.isEmpty;

    final titleText = isNewStudent
        ? (isArabic ? 'مرحباً بك في منصة أكادمكس (Acadmix)' : 'Welcome to Acadmix AI Platform')
        : hasFailed
            ? (isArabic ? 'تنبيه خطة التخرج والرسوب الأكاديمي' : 'Degree Audit & Retake Alert')
            : s.smartAiInsightHeader;

    final bodyText = isNewStudent
        ? (isArabic
            ? 'ابدأ إعداد مسارك الدراسي بتحديد الفرقة والمقررات المسجلة لتحليل معدلك التراكمي وتفعيل جميع أدوات الذكاء الاصطناعي.'
            : 'Get started by configuring your academic year and enrolled courses to unlock GPA forecasting and AI copilot tools.')
        : hasFailed
        ? (isArabic
            ? 'لديك $failedListText كمقررات غير مجتازة من سنوات سابقة. إعادتها واجتيازها هذا الفصل يرفع معدلك التراكمي إلى +${(profileState.cumulativeGpa + 0.35).toStringAsFixed(2)} ويضمن عدم تأخر التخرج.'
            : 'You have unpassed courses ($failedListText) from previous terms. Retaking them elevates your GPA to +${(profileState.cumulativeGpa + 0.35).toStringAsFixed(2)} and keeps your graduation on track.')
        : (isArabic
            ? 'معدلك التراكمي الحالي ${profileState.cumulativeGpa} مع خطة دراسية منتظمة. تركيزك في مواد هذا الفصل الدراسي يرفع ترتيبك ضمن قائمة الشرف.'
            : s.smartAiInsightBody);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.idCardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        boxShadow: const [
          BoxShadow(
            color: Color(0x240F255C),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  hasFailed ? Icons.warning_amber_rounded : Icons.auto_awesome,
                  color: hasFailed ? const Color(0xFFFBBF24) : const Color(0xFF5EEAD4),
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titleText,
                  style: TextStyle(
                    color: hasFailed ? const Color(0xFFFDE68A) : const Color(0xFF93C5FD),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            bodyText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => context.push('/academic-setup'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.exploreStudyPlan,
                  style: TextStyle(
                    color: hasFailed ? const Color(0xFFFDE68A) : const Color(0xFF5EEAD4),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  isArabic ? Icons.arrow_back : Icons.arrow_forward,
                  size: 14,
                  color: hasFailed ? const Color(0xFFFDE68A) : const Color(0xFF5EEAD4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectNatureAnalysisCard(AppStrings s, AcademicProfileState profileState, bool isArabic) {
    double practicalSum = 0;
    int practicalCount = 0;
    double quantSum = 0;
    int quantCount = 0;
    double theorSum = 0;
    int theorCount = 0;

    for (final entry in profileState.passedCoursesWithGrades.entries) {
      final course = AcademixCoursesCatalog.allCourses.firstWhere(
        (c) => c.code == entry.key,
        orElse: () => AcademicCourse(code: entry.key, nameEn: entry.key, nameAr: entry.key, credits: 3, category: 'College'),
      );
      final record = PassedCourseRecord(course: course, grade: entry.value);
      final ratio = (record.gradePoints / 4.0).clamp(0.0, 1.0);

      switch (course.nature) {
        case CourseNature.practical:
          practicalSum += ratio;
          practicalCount++;
          break;
        case CourseNature.quantitative:
          quantSum += ratio;
          quantCount++;
          break;
        case CourseNature.theoretical:
          theorSum += ratio;
          theorCount++;
          break;
      }
    }

    final double practicalScore = practicalCount > 0 ? (practicalSum / practicalCount) : 0.0;
    final double quantitativeScore = quantCount > 0 ? (quantSum / quantCount) : 0.0;
    final double theoreticalScore = theorCount > 0 ? (theorSum / theorCount) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.pie_chart_outline_rounded, color: AppColors.primaryRoyalBlue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isArabic ? 'تصنيف طبيعة المواد ومستوى الإتقان' : 'Course Nature Mastery Profile',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  isArabic ? 'تحليل ذكي' : 'AI Nature Tag',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryRoyalBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isArabic
                ? 'تحليل قدراتك الأكاديمية بحسب نوع المقرر (عملي/كودينج، رياضي/مسائل، نظري/إداري)'
                : 'Cognitive performance breakdown by course nature (Practical, Quantitative, Theoretical)',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),

          if (profileState.passedCoursesWithGrades.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isArabic
                    ? 'في انتظار رصد المواد الأولى. سيقوم الذكاء الاصطناعي بتصنيف أدائك (عملي/كودينج، رياضي/مسائل، ونظري) فور تسجيل المقررات ورصد درجاتها.'
                    : 'Awaiting initial course grades. AI nature analysis (Practical, Quantitative, Theoretical) activates automatically once grades are recorded.',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
            )
          else ...[
            // 1. Practical & Coding
            _buildNatureProgressRow(
              label: isArabic ? 'عملي وبرمجي (كودينج ونظم)' : 'Practical & Coding (Dev/IS)',
              score: practicalScore,
              color: const Color(0xFF0284C7),
              bg: const Color(0xFFE0F2FE),
              icon: Icons.code_rounded,
              badge: practicalScore >= 0.8
                  ? (isArabic ? 'نقطة قوة 🔥' : 'Strong Suit 🔥')
                  : (isArabic ? 'جيد ⭐' : 'Good ⭐'),
              badgeColor: const Color(0xFF0369A1),
              badgeBg: const Color(0xFFE0F2FE),
            ),
            const SizedBox(height: 12),

            // 2. Quantitative & Math
            _buildNatureProgressRow(
              label: isArabic ? 'رياضي ومسائل (محاسبة وإحصاء)' : 'Quantitative & Math (Acc/Stat)',
              score: quantitativeScore,
              color: const Color(0xFFD97706),
              bg: const Color(0xFFFEF3C7),
              icon: Icons.calculate_outlined,
              badge: quantitativeScore >= 0.8
                  ? (isArabic ? 'نقطة قوة 🔥' : 'Strong Suit 🔥')
                  : (isArabic ? 'يحتاج تدريب ⚠️' : 'Needs Practice ⚠️'),
              badgeColor: const Color(0xFFB45309),
              badgeBg: const Color(0xFFFEF3C7),
            ),
            const SizedBox(height: 12),

            // 3. Theoretical & Management
            _buildNatureProgressRow(
              label: isArabic ? 'نظري ومفاهيمي (إدارة وتسويق)' : 'Theoretical & Management',
              score: theoreticalScore,
              color: const Color(0xFF16A34A),
              bg: const Color(0xFFDCFCE7),
              icon: Icons.menu_book_rounded,
              badge: theoreticalScore >= 0.8
                  ? (isArabic ? 'جيد جداً ⭐' : 'Very Good ⭐')
                  : (isArabic ? 'متوسط 💡' : 'Average 💡'),
              badgeColor: const Color(0xFF15803D),
              badgeBg: const Color(0xFFDCFCE7),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNatureProgressRow({
    required String label,
    required double score,
    required Color color,
    required Color bg,
    required IconData icon,
    required String badge,
    required Color badgeColor,
    required Color badgeBg,
  }) {
    final pct = (score * 100).toInt();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(icon, size: 15, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMain),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badge,
                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: badgeColor),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$pct%',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: score,
            minHeight: 7,
            backgroundColor: AppColors.surfaceSecondary,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildAiAcademicCopilotTools(BuildContext context, AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final currentCourses = profileState.approvedTermCourseCodes.toList();
    final activeCourseCode = currentCourses.isNotEmpty ? currentCourses.first : 'MIS303';
    final activeCourse = AcademixCoursesCatalog.allCourses.firstWhere(
      (c) => c.code == activeCourseCode,
      orElse: () => AcademicCourse(code: activeCourseCode, nameEn: activeCourseCode, nameAr: activeCourseCode, credits: 3, category: 'College'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome, size: 18, color: AppColors.primaryRoyalBlue),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                isArabic ? 'أدوات الذكاء الاصطناعي الأكاديمية (AI Academic Copilot)' : 'AI Academic Copilot Suite',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMain,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // AI Advising Chatbot Hero Card
        InkWell(
          onTap: () => AiAdvisingChatbotModal.show(context, profileState),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF0D9488)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.psychology_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? 'شات بوت الإرشاد الأكاديمي الذكي 🤖'
                            : 'AI Advising Chatbot 🤖',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isArabic
                            ? 'استشارات فورية بالعامية أو الفصحى استناداً لمعدلك وموادك ولائحة الكلية'
                            : 'Live counsel based on your live GPA, passed courses & catalog',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.15,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            // 0. ML Course Success Predictor
            _buildCopilotToolCard(
              context: context,
              icon: Icons.online_prediction_rounded,
              iconColor: const Color(0xFF059669),
              iconBg: const Color(0xFFD1FAE5),
              title: isArabic ? 'مؤشر نجاح استشاري تقديري' : 'Advisory Success Estimate',
              subtitle: isArabic ? 'احتمالية التفوق بالمقرر' : 'Forecast grade mastery',
              onTap: () => CourseSuccessPredictorModal.show(
                context,
                profileState: profileState,
                initialCourseCode: activeCourse.code,
              ),
            ),

            // 1. Final Target Predictor
            _buildCopilotToolCard(
              context: context,
              icon: Icons.calculate_outlined,
              iconColor: const Color(0xFF2563EB),
              iconBg: const Color(0xFFEFF6FF),
              title: isArabic ? 'حاسبة تقديرية لدرجة الفاينال' : 'Final Grade Estimator',
              subtitle: isArabic ? 'احسب درجاتك لتضمن A أو B' : 'Calculate marks to secure A',
              onTap: () => FinalGradeCalculatorModal.show(
                context,
                courseCode: activeCourse.code,
                courseName: activeCourse.localizedName(isArabic),
              ),
            ),

            // 2. Lecture Quiz AI
            _buildCopilotToolCard(
              context: context,
              icon: Icons.quiz_outlined,
              iconColor: const Color(0xFF0D9488),
              iconBg: const Color(0xFFCCFBF1),
              title: isArabic ? 'مولد أسئلة المحاضرات' : 'Lecture-to-Quiz AI',
              subtitle: isArabic ? '10 أسئلة MCQ وشرحها' : '10 Instant MCQs & Quiz',
              onTap: () => LectureQuizAiModal.show(
                context,
                courseCode: activeCourse.code,
                courseName: activeCourse.localizedName(isArabic),
              ),
            ),

            // 3. Drop Risk & Rescue Plan
            _buildCopilotToolCard(
              context: context,
              icon: Icons.shield_outlined,
              iconColor: const Color(0xFFDC2626),
              iconBg: const Color(0xFFFEE2E2),
              title: isArabic ? 'إنذار التعثر والإنقاذ' : 'Drop Risk & Rescue',
              subtitle: isArabic ? 'خطة 7 أيام لتجاوز الخطر' : '7-Day Emergency Rescue Plan',
              onTap: () {
                final gpaBaseline = profileState.cumulativeGpa > 0
                    ? ((profileState.cumulativeGpa / 4.0) * 34.0).clamp(10.0, 38.0)
                    : 20.0;
                DropRiskRescueModal.show(
                  context,
                  courseCode: activeCourse.code,
                  courseName: activeCourse.localizedName(isArabic),
                  currentScore: double.parse(gpaBaseline.toStringAsFixed(1)),
                );
              },
            ),

            // 4. Prerequisite Gap Detector
            _buildCopilotToolCard(
              context: context,
              icon: Icons.linear_scale_rounded,
              iconColor: const Color(0xFF9333EA),
              iconBg: const Color(0xFFF3E8FF),
              title: isArabic ? 'تحليل المتطلبات السابقة' : 'Prerequisite Gap',
              subtitle: isArabic ? 'فحص الأساس المفقود' : 'Diagnose foundational gaps',
              onTap: () => PrerequisiteGapDetectorModal.show(
                context,
                currentCourseCode: activeCourse.code,
                currentCourseName: activeCourse.localizedName(isArabic),
              ),
            ),

            // 5. Assignment Breakdown
            _buildCopilotToolCard(
              context: context,
              icon: Icons.checklist_rtl_rounded,
              iconColor: const Color(0xFFEA580C),
              iconBg: const Color(0xFFFFEDD5),
              title: isArabic ? 'مفكك المشروعات' : 'Assignment Breakdown',
              subtitle: isArabic ? 'جدولة أسبوعية للتسليمات' : 'Milestones scheduler',
              onTap: () => AssignmentBreakdownModal.show(
                context,
                profileState: profileState,
              ),
            ),

            // 6. Study Technique Matcher
            _buildCopilotToolCard(
              context: context,
              icon: Icons.psychology_outlined,
              iconColor: const Color(0xFF059669),
              iconBg: const Color(0xFFD1FAE5),
              title: isArabic ? 'أسلوب المذاكرة' : 'Study Technique Matcher',
              subtitle: isArabic ? 'تشخيص الطريقة الأنسب' : 'Match technique to nature',
              onTap: () => StudyTechniqueModal.show(
                context,
                courseName: activeCourse.localizedName(isArabic),
                profileState: profileState,
              ),
            ),

            // 7. Academic Petitions & Grievances
            _buildCopilotToolCard(
              context: context,
              icon: Icons.gavel_rounded,
              iconColor: const Color(0xFF4F46E5),
              iconBg: const Color(0xFFEEF2FF),
              title: isArabic ? 'الالتماسات والتظلمات الأكاديمية' : 'Petitions & Grievances',
              subtitle: isArabic ? 'أعذار، تظلم درجات، انسحاب مقرر' : 'Grade appeal & excuse request',
              onTap: () => AcademicPetitionsModal.show(context, profileState),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCopilotToolCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? Theme.of(context).cardColor : AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            border: Border.all(color: isDark ? Theme.of(context).dividerColor : AppColors.borderSubtle),
            boxShadow: AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const Spacer(),
              Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.scaffoldBackground : AppColors.textMain,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 9.5,
                  color: isDark ? const Color(0xFFA89F91) : AppColors.textMuted,
                  height: 1.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}




