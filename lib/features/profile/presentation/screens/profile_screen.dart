import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../academic_copilot/presentation/widgets/auto_portfolio_cv_modal.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../../auth/data/auth_service.dart';

class ProfileAndSignOutScreen extends StatelessWidget {
  const ProfileAndSignOutScreen({super.key});

  void _showSignOutModal(BuildContext context, AppStrings s, AcademicProfileState profileState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
          boxShadow: [
            BoxShadow(
              color: Color(0x35000000),
              blurRadius: 30,
              offset: Offset(0, -8),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            // Warning Icon
            Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF3C7),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text(
                  '!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFD97706),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Modal Title
            Text(
              s.signOutDialogTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 8),

            // Subtitle
            Text(
              s.signOutDialogSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),

            // Session Info Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_outline, size: 14, color: AppColors.textMuted),
                          const SizedBox(width: 4),
                          Text(
                            s.activeUserLabel,
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          profileState.studentName.isNotEmpty
                              ? '${profileState.studentName} (${profileState.studentId.isNotEmpty ? profileState.studentId : "student"}@academix.app)'
                              : (s.isArabic ? 'طالب مستجد (طالب جديد)' : 'New Student (Fresh Record)'),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_done_outlined, size: 14, color: AppColors.accentTeal),
                          const SizedBox(width: 4),
                          Text(
                            s.cloudSyncStatus,
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          s.syncedMinutesAgo,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentTeal,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Action Buttons: Cancel & Sign Out
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.borderSubtle),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        s.cancel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMain,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await AuthService().signOut();
                        if (!context.mounted) return;
                        context.read<AcademicProfileCubit>().resetProfile();
                        if (context.mounted) context.go('/login');
                      },
                      icon: const Icon(Icons.logout, size: 16, color: Colors.white),
                      label: Text(
                        s.signOut,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.destructiveRed,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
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
            title: Text(
              s.tabProfile,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screenMarginHorizontal,
              vertical: 8.0,
            ),
            child: Column(
              children: [
                // 1. Profile Avatar & User Details
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primaryRoyalBlue, width: 2.5),
                          image: const DecorationImage(
                            image: AssetImage('assets/student_avatar.jpg'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        profileState.studentName.isNotEmpty
                            ? profileState.studentName
                            : (isArabic ? 'طالب مستجد' : 'New Student'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profileState.studentId.isNotEmpty
                            ? '${profileState.studentId}@academix.app'
                            : 'student@academix.app',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Text(
                          s.activeMatriculatedStudent,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF166534),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Digital Student ID Card
                _buildStudentIdCard(s, profileState),
                const SizedBox(height: 24),

                // 3. Settings & Academic Account
                Align(
                  alignment: isArabic ? Alignment.centerRight : Alignment.centerLeft,
                  child: Text(
                    s.academicAccount,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textLight,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                    side: const BorderSide(color: AppColors.borderSubtle),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.badge_outlined, color: AppColors.primaryRoyalBlue, size: 20),
                        ),
                        title: Text(
                          isArabic ? 'السيرة الأكاديمية الذكية (Auto-CV / Portfolio)' : 'Verified Academic Portfolio (CV)',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          isArabic ? 'عرض وتصدير المهارات المعتمدة وتقرير الجاهزية لسوق العمل' : 'Export verified competencies and market fit report',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                        onTap: () => AutoPortfolioCvModal.show(context, profileState),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDF4FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.edit_note_outlined, color: Color(0xFF9333EA), size: 20),
                        ),
                        title: Text(
                          s.editAcademicProfile,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${profileState.completedCredits} Cr • GPA: ${profileState.cumulativeGpa}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                        onTap: () => context.push('/academic-setup'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.notifications_outlined, color: AppColors.primaryRoyalBlue, size: 20),
                        ),
                        title: Text(
                          s.notificationPreferences,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                        onTap: () => _showNotificationPreferencesModal(context, s),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.language, color: AppColors.accentTeal, size: 20),
                        ),
                        title: Text(
                          s.languageSettings,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            s.switchLanguage,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryRoyalBlue,
                            ),
                          ),
                        ),
                        onTap: () => context.read<LocaleCubit>().toggleLocale(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Reset Academic Record & Start Fresh
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          title: Text(isArabic ? 'تصفير السجل الأكاديمي؟' : 'Reset Academic Record?'),
                          content: Text(
                            isArabic
                                ? 'سيتم مسح كافة البيانات والمقررات المسجلة والسابقة لتبدأ من جديد كطالب مستجد.'
                                : 'All recorded courses and personal info will be reset so you can start clean from scratch.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(s.cancel),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.destructiveRed,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                context.read<AcademicProfileCubit>().resetProfile();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isArabic ? 'تم تصفير السجل الأكاديمي بنجاح' : 'Academic profile reset successfully'),
                                    backgroundColor: AppColors.emeraldGreen,
                                  ),
                                );
                              },
                              child: Text(isArabic ? 'تصفير الكل' : 'Reset All'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.restart_alt, size: 18, color: Color(0xFFD97706)),
                    label: Text(
                      isArabic ? 'تصفير السجل الأكاديمي والبدء من جديد' : 'Reset Academic Record (Start Fresh)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFDE68A)),
                      backgroundColor: const Color(0xFFFFFBEB),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 4. Sign Out Button (Opens Bottom Sheet Modal)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () => _showSignOutModal(context, s, profileState),
                    icon: const Icon(Icons.logout, size: 18, color: AppColors.destructiveRed),
                    label: Text(
                      s.signOut,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.destructiveRed,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      backgroundColor: const Color(0xFFFEF2F2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStudentIdCard(AppStrings s, AcademicProfileState profileState) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.idCardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        boxShadow: const [
          BoxShadow(
            color: Color(0x330F255C),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  s.universityFullName,
                  style: const TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Color(0xFFEAB308),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'STUDENT NAME',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          Text(
            profileState.studentName.isNotEmpty
                ? profileState.studentName
                : (s.isArabic ? 'طالب مستجد' : 'New Student'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'STUDENT ID',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      profileState.studentId.isNotEmpty
                          ? profileState.studentId
                          : '---',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'ACADEMIC YEAR',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      profileState.academicYear,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0x33FFFFFF), height: 1),
          const SizedBox(height: 12),

          // Barcode Graphic & Code
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '| | ||||| | ||| |||| | |||||||| | || 8842 9932',
                  style: TextStyle(
                    color: Color(0xFF93C5FD),
                    fontFamily: 'monospace',
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(Icons.qr_code_2, size: 18, color: AppColors.idCardBackground),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showNotificationPreferencesModal(BuildContext context, AppStrings s) {
    bool gradeAlerts = true;
    bool dropRiskAlerts = true;
    bool peerInvites = true;
    bool taskDeadlines = true;
    bool facultyAnnouncements = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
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
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.notifications_active_outlined, color: AppColors.primaryRoyalBlue, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.isArabic ? 'تفضيلات الإشعارات الأكاديمية' : 'Notification Preferences',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile.adaptive(
                  value: gradeAlerts,
                  activeTrackColor: AppColors.primaryRoyalBlue,
                  title: Text(
                    s.isArabic ? 'تنبيهات الدرجات ورصد الكويزات' : 'Grades & Coursework Alerts',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    s.isArabic ? 'إشعار فوري عند رصد درجات الميدترم أو الأعمال الفصلية' : 'Instant alert when grades are recorded',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  onChanged: (val) => setModalState(() => gradeAlerts = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  value: dropRiskAlerts,
                  activeTrackColor: AppColors.destructiveRed,
                  title: Text(
                    s.isArabic ? 'إنذار مبكر للتعثر وخطة الإنقاذ' : 'Drop Risk & Early Rescue Alert',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    s.isArabic ? 'تنبيه ذكي إذا انخفضت درجات الشهرين الأولين عن 50%' : 'AI rescue plan if first 2-month grades drop',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  onChanged: (val) => setModalState(() => dropRiskAlerts = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  value: peerInvites,
                  activeTrackColor: AppColors.accentTeal,
                  title: Text(
                    s.isArabic ? 'دعوات جلسات المذاكرة وتبادل المهارات' : 'Peer Study & Skill Swap Requests',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    s.isArabic ? 'استقبال دعوات الزملاء المطابقين لمهاراتك في الدفعة' : 'Receive study collaboration invites from peers',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  onChanged: (val) => setModalState(() => peerInvites = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  value: taskDeadlines,
                  activeTrackColor: AppColors.primaryRoyalBlue,
                  title: Text(
                    s.isArabic ? 'تذكيرات مواعيد تسليم التكليفات' : 'Assignment Deadlines Reminders',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    s.isArabic ? 'تنبيه قبل ميعاد تسليم الأبحاث والمشاريع بـ 48 ساعة' : 'Alert 48 hours before assignment due dates',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  onChanged: (val) => setModalState(() => taskDeadlines = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  value: facultyAnnouncements,
                  activeTrackColor: AppColors.primaryRoyalBlue,
                  title: Text(
                    s.isArabic ? 'إعلانات الكلية والتسجيل الأكاديمي' : 'Faculty Announcements & Registration',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    s.isArabic ? 'مواعيد فتح التسجيل واللوائح الأكاديمية وجداول الامتحانات' : 'Registration windows, bylaws & exam schedules',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  onChanged: (val) => setModalState(() => facultyAnnouncements = val),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            s.isArabic
                                ? 'تم حفظ تفضيلات الإشعارات بنجاح!'
                                : 'Notification preferences saved successfully!',
                          ),
                          backgroundColor: AppColors.accentTeal,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryRoyalBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      s.isArabic ? 'حفظ التفضيلات' : 'Save Preferences',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }
}
