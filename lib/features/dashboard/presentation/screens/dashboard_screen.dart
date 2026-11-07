import 'package:flutter/material.dart';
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
import '../../../academic_copilot/presentation/widgets/lecture_quiz_ai_modal.dart';
import '../../../academic_copilot/presentation/widgets/prerequisite_gap_detector_modal.dart';
import '../../../academic_copilot/presentation/widgets/study_technique_modal.dart';
import '../../../onboarding/data/eelu_courses_catalog.dart';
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
  int _unreadNotifications = 1;

  void _showNotificationsModal(
    BuildContext context,
    AcademicProfileState profileState,
    AppStrings s,
    bool isArabic,
  ) {
    setState(() {
      _unreadNotifications = 0;
    });

    final failedCourses = profileState.getFailedOrUnpassedCourses();
    final currentCourses = profileState.currentTermCourseCodes;
    final completedCredits = profileState.completedCredits;
    final remainingCredits = (132 - completedCredits).clamp(0, 132);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
        ),
        padding: const EdgeInsets.all(24),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.notifications_active, color: AppColors.primaryRoyalBlue, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isArabic ? 'الإشعارات والتنبيهات الأكاديمية' : 'Academic Notifications',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isArabic ? 'تم تحديد جميع الإشعارات كمقروءة' : 'All notifications marked as read'),
                        backgroundColor: AppColors.accentTeal,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Text(
                    isArabic ? 'تعليم الكل كمقروء' : 'Mark all read',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primaryRoyalBlue),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Notification 1: Registration Status
            _buildNotificationTile(
              icon: Icons.app_registration_rounded,
              iconColor: AppColors.primaryRoyalBlue,
              iconBg: const Color(0xFFEFF6FF),
              title: isArabic ? 'حالة تسجيل المقررات للفصل الحالي' : 'Term Registration Status',
              subtitle: currentCourses.isNotEmpty
                  ? (isArabic
                      ? 'تم تسجيل ${currentCourses.length} مقررات بنجاح للفصل الحالي (${currentCourses.join(', ')})'
                      : '${currentCourses.length} courses registered for current term (${currentCourses.join(', ')})')
                  : (isArabic
                      ? 'تنبيه: لم تقم بتسجيل مقررات هذا الفصل حتى الآن. اضغط لبدء التسجيل.'
                      : 'Notice: No courses registered for current term yet. Tap to configure.'),
              time: isArabic ? 'اليوم' : 'Today',
            ),
            const Divider(height: 16),

            // Notification 2: Degree Audit
            _buildNotificationTile(
              icon: Icons.school_rounded,
              iconColor: AppColors.accentTeal,
              iconBg: AppColors.accentTealLight,
              title: isArabic ? 'تدقيق الساعات المعتمدة للتخرج' : 'Graduation Credits Audit',
              subtitle: isArabic
                  ? 'أتممت $completedCredits ساعة معتمدة. متبقي $remainingCredits ساعة لاستيفاء 132 ساعة تخرج.'
                  : 'Completed $completedCredits credits. $remainingCredits credits remaining out of 132.',
              time: isArabic ? 'أمس' : 'Yesterday',
            ),
            const Divider(height: 16),

            // Notification 3: Drop Risk / Retake Alert
            if (failedCourses.isNotEmpty)
              _buildNotificationTile(
                icon: Icons.warning_amber_rounded,
                iconColor: AppColors.destructiveRed,
                iconBg: const Color(0xFFFEE2E2),
                title: isArabic ? 'تنبيه الرسوب الأكاديمي' : 'Academic Retake Alert',
                subtitle: isArabic
                    ? 'لديك ${failedCourses.length} مقرر للإعادة (${failedCourses.map((c) => c.code).join(', ')}). إعادتها مطلوبة لرفع المعدل التراكمي.'
                    : 'You have ${failedCourses.length} unpassed courses (${failedCourses.map((c) => c.code).join(', ')}). Retaking them elevates your GPA.',
                time: isArabic ? 'منذ 3 أيام' : '3d ago',
              )
            else
              _buildNotificationTile(
                icon: Icons.check_circle_outline,
                iconColor: const Color(0xFF16A34A),
                iconBg: const Color(0xFFF0FDF4),
                title: isArabic ? 'الاستقرار الأكاديمي ممتاز' : 'Good Academic Standing',
                subtitle: isArabic
                    ? 'لا توجد أي مقررات رسوب متراكمة في سجلك الأكاديمي حتى الآن.'
                    : 'No unpassed backlogged courses detected in your record.',
                time: isArabic ? 'منذ 3 أيام' : '3d ago',
              ),
            const Divider(height: 16),

            // Notification 4: Midterm & Deadlines
            _buildNotificationTile(
              icon: Icons.calendar_month_outlined,
              iconColor: const Color(0xFFD97706),
              iconBg: const Color(0xFFFEF3C7),
              title: isArabic ? 'التقويم الجامعي ومواعيد التسليم' : 'Academic Calendar & Deadlines',
              subtitle: isArabic
                  ? 'تذكير: رصد درجات الكويزات والأعمال الفصلية ينتهي خلال الأسبوعين القادمين.'
                  : 'Reminder: Coursework and quiz grading locks within the next two weeks.',
              time: isArabic ? 'منذ أسبوع' : '1w ago',
            ),
            const SizedBox(height: 18),

            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryRoyalBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  isArabic ? 'إغلاق' : 'Close',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String time,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    time,
                    style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted, height: 1.3),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return BlocBuilder<AcademicProfileCubit, AcademicProfileState>(
      builder: (context, profileState) {
        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.scaffoldBackground,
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
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        profileState.studentName.isNotEmpty
                            ? profileState.studentName
                            : (isArabic ? 'طالب مستجد' : 'New Student'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${profileState.degreeProgram.split('(').first.trim()} • ${profileState.academicYear.split('(').first.trim()}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.primaryRoyalBlue,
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
              // Notification Bell with Red Badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    margin: const EdgeInsets.only(right: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.notifications_outlined, size: 20, color: AppColors.textMain),
                      onPressed: () => _showNotificationsModal(context, profileState, s, isArabic),
                    ),
                  ),
                  if (_unreadNotifications > 0)
                    Positioned(
                      top: 8,
                      right: 22,
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: const BoxDecoration(
                          color: AppColors.destructiveRed,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '$_unreadNotifications',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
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
                // 1. Academic Key Metrics Section Title & Term Tag
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        s.academicKeyMetrics,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Text(
                        s.termSpring2026,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryRoyalBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 2. Metrics Dual Cards (GPA & Credits)
                Row(
                  children: [
                    Expanded(
                      child: _buildGpaCard(s, profileState, isArabic),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCreditsCard(s, profileState, isArabic),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. Attendance Rate Card
                _buildAttendanceCard(s, profileState, isArabic),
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

                // 7. AI Academic Copilot Tools Suite
                _buildAiAcademicCopilotTools(context, s, profileState, isArabic),
                const SizedBox(height: 14),

                // 8. Enrolled Semester Courses (Synced live with current registration & retakes)
                _buildEnrolledCoursesCard(context, s, profileState, isArabic),
                const SizedBox(height: 14),

                // 9. Smart AI Curricular Insight Banner
                _buildSmartAiInsightBanner(context, s, isArabic, profileState),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGpaCard(AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final isPassing = profileState.cumulativeGpa >= 2.0;
    final standingLabel = profileState.cumulativeGpa >= 3.6
        ? s.deansHonorList
        : PassedCourseRecord.standingFromGpa(profileState.cumulativeGpa, isArabic);

    return Container(
      padding: const EdgeInsets.all(14),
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
                  s.cumulativeGpa,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w500),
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
                child: const Text(
                  '+0.12',
                  style: TextStyle(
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
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMain,
                  ),
                ),
                const TextSpan(
                  text: '/ 4.0',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreditsCard(AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final completed = profileState.completedCredits;
    final percent = ((completed / 132.0) * 100).clamp(0, 100).toStringAsFixed(1);
    final remaining = (132 - completed).clamp(0, 132);

    return Container(
      padding: const EdgeInsets.all(14),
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
                  s.completedCredits,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  '$percent%',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryBlueLight,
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
                  text: '$completed ',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMain,
                  ),
                ),
                const TextSpan(
                  text: '/ 132',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isArabic ? '$remaining ساعة متبقية للتخرج' : '$remaining credits to graduate',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard(AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final hasEnrolled = profileState.currentTermCourseCodes.isNotEmpty;
    final double attendanceRatio = hasEnrolled ? 0.92 : 0.0;
    final String attendancePct = hasEnrolled ? '92%' : '0%';
    final String statusText = hasEnrolled
        ? s.excellentStanding
        : (isArabic ? 'في انتظار بدء المحاضرات' : 'No Lectures Logged Yet');
    final String subText = hasEnrolled
        ? s.lecturesCount
        : (isArabic ? 'سجل مواد الفصل لتتبع الحضور' : 'Register courses to track attendance');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Row(
        children: [
          // Circular Progress Indicator
          SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: attendanceRatio,
                  strokeWidth: 5.5,
                  backgroundColor: const Color(0xFFF1F5F9),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    hasEnrolled ? AppColors.accentTeal : AppColors.textLight,
                  ),
                  strokeCap: StrokeCap.round,
                ),
                Text(
                  attendancePct,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: hasEnrolled ? AppColors.textMain : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.attendanceRate,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: hasEnrolled ? const Color(0xFF0F766E) : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subText,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textLight,
                  ),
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
                color: const Color(0xFFF8FAFC),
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
            SizedBox(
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
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          const style = TextStyle(
                            color: AppColors.textLight,
                            fontWeight: FontWeight.w600,
                            fontSize: 10,
                          );
                          String text = '';
                          switch (value.toInt()) {
                            case 0:
                              text = 'F22';
                              break;
                            case 1:
                              text = 'S23';
                              break;
                            case 2:
                              text = 'F23';
                              break;
                            case 3:
                              text = 'S24';
                              break;
                            case 4:
                              text = 'S25 (${profileState.cumulativeGpa})';
                              break;
                          }
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(text, style: style),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: 4,
                  minY: 2.8,
                  maxY: 3.8,
                  lineBarsData: [
                    LineChartBarData(
                      spots: const [
                        FlSpot(0, 3.10),
                        FlSpot(1, 3.22),
                        FlSpot(2, 3.28),
                        FlSpot(3, 3.35),
                        FlSpot(4, 3.45),
                      ],
                      isCurved: true,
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
        final course = EeluCoursesCatalog.allCourses.firstWhere(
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
                color: const Color(0xFFF8FAFC),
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
                        backgroundColor: const Color(0xFFF1F5F9),
                        valueColor: AlwaysStoppedAnimation<Color>(comp['color'] as Color),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildEnrolledCoursesCard(BuildContext context, AppStrings s, AcademicProfileState profileState, bool isArabic) {
    final failedCodes = profileState.getFailedOrUnpassedCourses().map((c) => c.code).toSet();
    final enrolledCodes = profileState.currentTermCourseCodes.toList();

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
                  isArabic
                      ? 'مقرراتك المسجلة هذا الترم (${enrolledCodes.length} مقررات)'
                      : 'Enrolled Courses (${enrolledCodes.length} Courses)',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textMain),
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
                  '${profileState.currentTermCredits} Cr',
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
                      isArabic ? 'لم تسجل أي مواد لهذا الترم بعد.' : 'No courses enrolled yet.',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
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
                ),
              ),
            )
          else
            ...enrolledCodes.map((code) {
              final course = EeluCoursesCatalog.allCourses.firstWhere(
                (c) => c.code == code,
                orElse: () => AcademicCourse(code: code, nameEn: code, nameAr: code, credits: 3, category: 'College'),
              );
              final isRetake = failedCodes.contains(code);

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isRetake ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isRetake ? const Color(0xFFFDE68A) : AppColors.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: isRetake ? const Color(0xFFFEF3C7) : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        course.code,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isRetake ? const Color(0xFFD97706) : AppColors.primaryRoyalBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.localizedName(isArabic),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${course.credits} Cr • ${course.department}',
                            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isRetake ? AppColors.destructiveRed : AppColors.accentTeal,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isRetake ? (isArabic ? 'إعادة' : 'Retake') : (isArabic ? 'نظامي' : 'Core'),
                        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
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
      final course = EeluCoursesCatalog.allCourses.firstWhere(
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

    final double practicalScore = practicalCount > 0 ? (practicalSum / practicalCount) : 0.88;
    final double quantitativeScore = quantCount > 0 ? (quantSum / quantCount) : 0.68;
    final double theoreticalScore = theorCount > 0 ? (theorSum / theorCount) : 0.82;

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
                color: const Color(0xFFF8FAFC),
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
            backgroundColor: const Color(0xFFF1F5F9),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildAiAcademicCopilotTools(BuildContext context, AppStrings s, AcademicProfileState profileState, bool isArabic) {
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

        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.35,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            // 1. Final Target Predictor
            _buildCopilotToolCard(
              context: context,
              icon: Icons.calculate_outlined,
              iconColor: const Color(0xFF2563EB),
              iconBg: const Color(0xFFEFF6FF),
              title: isArabic ? 'توقع درجة الفاينال' : 'Final Grade Predictor',
              subtitle: isArabic ? 'احسب درجاتك لتضمن A أو B' : 'Calculate marks to secure A',
              onTap: () => FinalGradeCalculatorModal.show(context),
            ),

            // 2. Lecture Quiz AI
            _buildCopilotToolCard(
              context: context,
              icon: Icons.quiz_outlined,
              iconColor: const Color(0xFF0D9488),
              iconBg: const Color(0xFFCCFBF1),
              title: isArabic ? 'مولد أسئلة المحاضرات' : 'Lecture-to-Quiz AI',
              subtitle: isArabic ? '10 أسئلة MCQ وشرحها' : '10 Instant MCQs & Quiz',
              onTap: () => LectureQuizAiModal.show(context),
            ),

            // 3. Drop Risk & Rescue Plan
            _buildCopilotToolCard(
              context: context,
              icon: Icons.shield_outlined,
              iconColor: const Color(0xFFDC2626),
              iconBg: const Color(0xFFFEE2E2),
              title: isArabic ? 'إنذار التعثر والإنقاذ' : 'Drop Risk & Rescue',
              subtitle: isArabic ? 'خطة 7 أيام لتجاوز الخطر' : '7-Day Emergency Rescue Plan',
              onTap: () => DropRiskRescueModal.show(
                context,
                courseCode: 'MIS303',
                courseName: isArabic ? 'قواعد البيانات (1)' : 'Database Systems (1)',
                currentScore: 18.0,
              ),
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
                currentCourseCode: 'MIS303',
                currentCourseName: isArabic ? 'قواعد البيانات (1)' : 'Database Systems (1)',
                prerequisiteCode: 'MIS201',
                prerequisiteName: isArabic ? 'مبادئ نظم المعلومات' : 'Intro to Info Systems',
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
              onTap: () => AssignmentBreakdownModal.show(context),
            ),

            // 6. Study Technique Matcher
            _buildCopilotToolCard(
              context: context,
              icon: Icons.psychology_outlined,
              iconColor: const Color(0xFF059669),
              iconBg: const Color(0xFFD1FAE5),
              title: isArabic ? 'أسلوب المذاكرة' : 'Study Technique Matcher',
              subtitle: isArabic ? 'تشخيص الطريقة الأنسب' : 'Match technique to nature',
              onTap: () => StudyTechniqueModal.show(context),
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
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textMain,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
