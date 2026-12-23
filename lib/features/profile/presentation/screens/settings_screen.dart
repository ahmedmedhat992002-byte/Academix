import 'package:flutter/material.dart';
import '../../../../core/logging/app_logger.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../about/presentation/widgets/academix_bylaws_bottom_sheet.dart';
import '../../../academic_copilot/presentation/widgets/auto_portfolio_cv_modal.dart';
import '../widgets/official_transcript_viewer_modal.dart';
import '../../../auth/data/auth_service.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../../../core/utils/friendly_error.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Notification preferences
  bool _notifyAdvisorOfficeHours = true;
  bool _notifyExamResults = true;
  bool _notifyAddDropDeadlines = true;
  bool _notifyGpaBoosters = true;
  bool _notifyAttendanceAlerts = false;

  // Appearance & Display
  bool _compactViewMode = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedPreferences();
  }

  Future<void> _loadSavedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _notifyAdvisorOfficeHours = prefs.getBool('pref_notify_advisor') ?? true;
        _notifyExamResults = prefs.getBool('pref_notify_exams') ?? true;
        _notifyAddDropDeadlines = prefs.getBool('pref_notify_deadlines') ?? true;
        _notifyGpaBoosters = prefs.getBool('pref_notify_boosters') ?? true;
        _notifyAttendanceAlerts = prefs.getBool('pref_notify_attendance') ?? false;
        _compactViewMode = prefs.getBool('pref_compact_view') ?? false;
        _isLoading = false;
      });
    } catch (error, stack) {
      AppLogger.warning('settings.load', error, stack);
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _savePreference(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setBool(key, value);
      if (!ok) throw StateError('Could not save preference $key.');
    } catch (error, stack) {
      AppLogger.error('settings.save', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(error))),
        );
      }
    }
  }

  void _showChangePasswordModal(BuildContext context, bool isArabic) {
    final oldPasswordCtrl = TextEditingController();
    final newPasswordCtrl = TextEditingController();
    final confirmPasswordCtrl = TextEditingController();
    bool obscureText = true;
    bool isUpdating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(modalCtx).viewInsets.bottom),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
              ),
              padding: const EdgeInsets.all(24),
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
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.lock_reset_rounded, color: AppColors.primaryRoyalBlue, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isArabic ? 'تحديث كلمة المرور الحقيقية' : 'Update Real Password',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: oldPasswordCtrl,
                      obscureText: obscureText,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'كلمة المرور الحالية' : 'Current Password',
                        prefixIcon: const Icon(Icons.lock_outline, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPasswordCtrl,
                      obscureText: obscureText,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'كلمة المرور الجديدة (6 أحرف على الأقل)' : 'New Password (min. 6 chars)',
                        prefixIcon: const Icon(Icons.vpn_key_outlined, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPasswordCtrl,
                      obscureText: obscureText,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'تأكيد كلمة المرور الجديدة' : 'Confirm New Password',
                        prefixIcon: const Icon(Icons.check_circle_outline, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Checkbox(
                          value: !obscureText,
                          activeColor: AppColors.primaryRoyalBlue,
                          onChanged: (val) {
                            setModalState(() {
                              obscureText = !(val ?? false);
                            });
                          },
                        ),
                        Text(
                          isArabic ? 'إظهار كلمات المرور' : 'Show passwords',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryNavyDeep,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: isUpdating
                          ? null
                          : () async {
                              final newPass = newPasswordCtrl.text.trim();
                              final confirmPass = confirmPasswordCtrl.text.trim();
                              if (newPass.isEmpty || confirmPass.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isArabic ? 'يرجى إدخال وتأكيد كلمة المرور الجديدة' : 'Please enter and confirm new password'),
                                    backgroundColor: AppColors.destructiveRed,
                                  ),
                                );
                                return;
                              }
                              if (newPass.length < 6) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isArabic ? 'كلمة المرور يجب ألا تقل عن 6 أحرف' : 'Password must be at least 6 characters'),
                                    backgroundColor: AppColors.destructiveRed,
                                  ),
                                );
                                return;
                              }
                              if (newPass != confirmPass) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isArabic ? 'كلمتا المرور غير متطابقتين' : 'Passwords do not match'),
                                    backgroundColor: AppColors.destructiveRed,
                                  ),
                                );
                                return;
                              }

                              setModalState(() => isUpdating = true);
                              final result = await AuthService().updateUserPassword(newPass);
                              if (!modalCtx.mounted) return;
                              setModalState(() => isUpdating = false);

                              if (result.isSuccess) {
                                Navigator.pop(ctx);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isArabic
                                          ? 'تم تحديث كلمة المرور في حسابك بنجاح! 🔒'
                                          : 'Password updated in your account successfully! 🔒',
                                    ),
                                    backgroundColor: AppColors.emeraldGreen,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(result.errorMessage ?? (isArabic ? 'فشل تحديث كلمة المرور' : 'Failed to update password')),
                                    backgroundColor: AppColors.destructiveRed,
                                  ),
                                );
                              }
                            },
                      child: isUpdating
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              isArabic ? 'تحديث كلمة المرور فعلياً' : 'Update Password Now',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _clearAppCache(BuildContext context, bool isArabic) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.cleaning_services_rounded, color: AppColors.primaryRoyalBlue, size: 22),
            const SizedBox(width: 8),
            Text(isArabic ? 'تفريغ الذاكرة المؤقتة؟' : 'Clear App Cache?'),
          ],
        ),
        content: Text(
          isArabic
              ? 'سيتم حذف كاش الصور والملفات المؤقتة وإعادة إنعاش التطبيق دون المساس بسجلك الأكاديمي أو حسابك.'
              : 'Cached images and temporary assets will be purged without affecting your academic record.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryRoyalBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              // Real memory & image cache clear
              PaintingBinding.instance.imageCache.clear();
              PaintingBinding.instance.imageCache.clearLiveImages();
              final prefs = await SharedPreferences.getInstance();
              final keys = prefs.getKeys();
              int clearedKeys = 0;
              for (final k in keys) {
                if (k.startsWith('cache_') || k.startsWith('temp_') || k.startsWith('query_')) {
                  await prefs.remove(k);
                  clearedKeys++;
                }
              }
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isArabic
                        ? 'تم تفريغ ذاكرة الصور والكاش ($clearedKeys عناصر مؤقتة) وتسريع التطبيق بنجاح! ⚡'
                        : 'Purged image cache & $clearedKeys temporary assets successfully! ⚡',
                  ),
                  backgroundColor: AppColors.emeraldGreen,
                ),
              );
            },
            child: Text(isArabic ? 'تفريغ الآن' : 'Clear Now'),
          ),
        ],
      ),
    );
  }

  void _showDepartmentAdvisorModal(BuildContext context, AcademicProfileState profileState, bool isArabic) {
    String selectedMajor = 'Management';
    String selectedMinor = AcademixCoursesCatalog.normalizeSubSpecialization(profileState.majorDepartment, profileState.minorDepartment);
    String selectedAdvisor = profileState.academicAdvisor.isNotEmpty
        ? profileState.academicAdvisor
        : (isArabic ? 'د. أحمد الصاوي' : 'Dr. Ahmed Sawy');

    final majors = ['Management'];
    final minors = ['Marketing', 'Accounting', 'Finance', 'Supply Chain Management', 'MIS'];
    final advisors = [
      isArabic ? 'د. أحمد الصاوي' : 'Dr. Ahmed Sawy',
      isArabic ? 'د. رانيا الشافعي' : 'Dr. Rania El-Shafie',
      isArabic ? 'د. محمود عبد العزيز' : 'Dr. Mahmoud Abdelaziz',
      isArabic ? 'م. طارق فهمي' : 'Eng. Tarek Fahmy',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(modalCtx).viewInsets.bottom),
            child: Container(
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
                        width: 44,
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
                          child: const Icon(Icons.school_rounded, color: AppColors.primaryRoyalBlue, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isArabic ? 'تعديل التخصص والمرشد الأكاديمي' : 'Update Department & Advisor',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Major dropdown
                    Text(isArabic ? 'التخصص الرئيسي (Major):' : 'Major Department:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.borderSubtle),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButton<String>(
                        value: majors.contains(selectedMajor) ? selectedMajor : majors.first,
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: majors.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => selectedMajor = val);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Minor dropdown
                    Text(isArabic ? 'التخصص الفرعي (Minor):' : 'Minor Department:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.borderSubtle),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButton<String>(
                        value: minors.contains(selectedMinor) ? selectedMinor : minors.first,
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: minors.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => selectedMinor = val);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Advisor dropdown
                    Text(isArabic ? 'المرشد الأكاديمي المعتمد:' : 'Academic Advisor:', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.borderSubtle),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButton<String>(
                        value: advisors.contains(selectedAdvisor) ? selectedAdvisor : advisors.first,
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: advisors.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                        onChanged: (val) {
                          if (val != null) setModalState(() => selectedAdvisor = val);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryRoyalBlue,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        context.read<AcademicProfileCubit>().updateDepartmentAndAdvisor(
                          major: selectedMajor,
                          minor: selectedMinor,
                          advisor: selectedAdvisor,
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isArabic
                                  ? 'تم تحديث التخصص والقسم والمرشد الأكاديمي بنجاح! 🎓'
                                  : 'Department & Advisor updated successfully! 🎓',
                            ),
                            backgroundColor: AppColors.emeraldGreen,
                          ),
                        );
                      },
                      child: Text(
                        isArabic ? 'حفظ التغييرات' : 'Save Changes',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showResetAccountDialog(BuildContext context, bool isArabic, AppStrings s) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.destructiveRed, size: 24),
            const SizedBox(width: 8),
            Text(isArabic ? 'تصفير السجل الأكاديمي؟' : 'Reset Academic Record?'),
          ],
        ),
        content: Text(
          isArabic
              ? 'تحذير: سيتم مسح كافة البيانات والمقررات المسجلة والسابقة لتبدأ من جديد كطالب مستجد. لا يمكن التراجع عن هذا الإجراء.'
              : 'Warning: All recorded courses and personal transcript info will be reset so you can start clean from scratch.',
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
                  content: Text(
                    isArabic ? 'تم تصفير السجل الأكاديمي بنجاح' : 'Academic profile reset successfully',
                  ),
                  backgroundColor: AppColors.emeraldGreen,
                ),
              );
              context.go('/academic-setup');
            },
            child: Text(isArabic ? 'تأكيد التصفير' : 'Confirm Reset'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSignOut(BuildContext context, AppStrings s, bool isArabic) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.logout_rounded, color: AppColors.destructiveRed, size: 22),
            const SizedBox(width: 8),
            Text(s.signOut),
          ],
        ),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من منظومة Acadmix؟'
              : 'Are you sure you want to sign out from Acadmix system?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructiveRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.signOut),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await AuthService().signOut();
      if (!context.mounted) return;
      context.read<AcademicProfileCubit>().resetProfile();
      if (!context.mounted) return;
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final isDark = context.watch<ThemeCubit>().state;

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryRoyalBlue)),
      );
    }

    return BlocBuilder<AcademicProfileCubit, AcademicProfileState>(
      builder: (context, profileState) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).cardColor,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                isArabic ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
                color: Theme.of(context).colorScheme.onSurface,
                size: 20,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              isArabic ? 'إعدادات المنظومة والتفضيلات' : 'Settings & Preferences',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            centerTitle: true,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(color: AppColors.borderSubtle, height: 1),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.screenMarginHorizontal, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Student Identity Mini Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                    border: Border.all(color: AppColors.borderSubtle),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x080F172A),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primaryRoyalBlue, width: 2),
                          image: const DecorationImage(
                            image: AssetImage('assets/student_avatar.jpg'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profileState.studentName.isNotEmpty
                                  ? profileState.studentName
                                  : (isArabic ? 'طالب جامعي مسجل' : 'Matriculated Student'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${isArabic ? "كود الطالب:" : "ID:"} ${profileState.studentId.isNotEmpty ? profileState.studentId : (isArabic ? "غير مسجل" : "Unset")} • ${profileState.degreeProgram.split('(').first.trim()}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                              ),
                              child: Text(
                                '${profileState.completedCredits} Cr • GPA: ${profileState.cumulativeGpa.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF166534),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Section: Academic & Account Settings
                _buildSectionHeader(isArabic ? 'السجل الأكاديمي والشهادات' : 'ACADEMIC RECORD & DEGREE', isArabic),
                _buildCardWrapper([
                  ListTile(
                    leading: _buildIconBadge(Icons.edit_note_rounded, const Color(0xFF9333EA), const Color(0xFFFAF5FF)),
                    title: Text(
                      isArabic ? 'تعديل السجل الأكاديمي والمقررات' : 'Edit Academic Setup & Courses',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'تحديث الفرقة، الفصول السابقة، والمقررات المسجلة حالياً' : 'Update year, passed grades, and current term courses',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => context.push('/academic-setup'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _buildIconBadge(Icons.badge_rounded, AppColors.primaryRoyalBlue, const Color(0xFFEFF6FF)),
                    title: Text(
                      isArabic ? 'السيرة الأكاديمية والمهارية (Auto-CV)' : 'Smart Academic Portfolio / CV',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'تصدير وثيقة الإنجازات والمهارات ومؤشر الجاهزية لسوق العمل' : 'Export verified competencies & market readiness',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => AutoPortfolioCvModal.show(context, profileState),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _buildIconBadge(Icons.picture_as_pdf_rounded, const Color(0xFFB45309), const Color(0xFFFEF3C7)),
                    title: Text(
                      isArabic ? 'كشف الدرجات الأكاديمي المعتمد (PDF)' : 'Official Transcript (PDF)',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'استخراج وطباعة كشف درجات موثق بختم ورمز QR الكتروني' : 'Export and print certified transcript with QR stamp',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => OfficialTranscriptViewerModal.show(context, profileState),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _buildIconBadge(Icons.school_rounded, const Color(0xFF2563EB), const Color(0xFFDBEAFE)),
                    title: Text(
                      isArabic ? 'التخصص والقسم الأكاديمي (تعديل)' : 'Major & Minor Department (Edit)',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${profileState.majorDepartment} (${isArabic ? "رئيسي" : "Major"}) • ${profileState.minorDepartment} (${isArabic ? "فرعي" : "Minor"})',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            profileState.academicAdvisor.isNotEmpty ? profileState.academicAdvisor : (isArabic ? 'د. أحمد الصاوي' : 'Dr. Sawy'),
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textMain),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.edit_note_rounded, size: 20, color: AppColors.primaryRoyalBlue),
                      ],
                    ),
                    onTap: () => _showDepartmentAdvisorModal(context, profileState, isArabic),
                  ),
                ]),
                const SizedBox(height: 20),

                // 3. Section: App Preferences & Language
                _buildSectionHeader(isArabic ? 'تفضيلات التطبيق والواجهة' : 'APP PREFERENCES & INTERFACE', isArabic),
                _buildCardWrapper([
                  ListTile(
                    leading: _buildIconBadge(Icons.language_rounded, AppColors.accentTeal, const Color(0xFFF0FDF4)),
                    title: Text(
                      isArabic ? 'لغة التطبيق (Language)' : 'App Language',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'اللغة الحالية: العربية' : 'Current Language: English',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        side: const BorderSide(color: AppColors.primaryRoyalBlue),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => context.read<LocaleCubit>().toggleLocale(),
                      child: Text(
                        isArabic ? 'English' : 'العربية',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryRoyalBlue,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: _buildIconBadge(Icons.dark_mode_outlined, const Color(0xFF64748B), AppColors.surfaceSecondary),
                    title: Text(
                      isArabic ? 'المظهر الليلي (Dark Mode)' : 'Dark Appearance',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'تبديل فوري لواجهة التطبيق للوضع المظلم وتوفير البطارية' : 'Switch app theme to dark mode immediately',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    value: isDark,
                    activeThumbColor: AppColors.primaryRoyalBlue,
                    onChanged: (val) {
                      context.read<ThemeCubit>().setDarkMode(val);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            val
                                ? (isArabic ? 'تم تفعيل الوضع الليلي 🌙' : 'Dark Mode activated 🌙')
                                : (isArabic ? 'تم تفعيل الوضع النهاري ☀️' : 'Light Mode activated ☀️'),
                          ),
                          duration: const Duration(seconds: 1),
                          backgroundColor: AppColors.primaryNavyDeep,
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: _buildIconBadge(Icons.view_agenda_outlined, const Color(0xFF0D9488), const Color(0xFFCCFBF1)),
                    title: Text(
                      isArabic ? 'عرض الجداول والمقررات المضغوط' : 'Compact Course Tiles View',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'عرض المزيد من المقررات في الشاشة دون الحاجة للتمرير' : 'Fit more enrolled courses on dashboard without scrolling',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    value: _compactViewMode,
                    activeThumbColor: AppColors.primaryRoyalBlue,
                    onChanged: (val) {
                      setState(() => _compactViewMode = val);
                      _savePreference('pref_compact_view', val);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            val
                                ? (isArabic ? 'تم تفعيل العرض المضغوط للجداول' : 'Compact view enabled')
                                : (isArabic ? 'تم تفعيل العرض القياسي' : 'Standard view enabled'),
                          ),
                          duration: const Duration(milliseconds: 900),
                        ),
                      );
                    },
                  ),
                ]),
                const SizedBox(height: 20),

                // 4. Section: Notifications & Academic Alerts
                _buildSectionHeader(isArabic ? 'التنبيهات والإشعارات الأكاديمية' : 'NOTIFICATIONS & ACADEMIC ALERTS', isArabic),
                _buildCardWrapper([
                  _buildToggleTile(
                    icon: Icons.person_pin_outlined,
                    iconColor: const Color(0xFF2563EB),
                    bgColor: const Color(0xFFEFF6FF),
                    title: isArabic ? 'مواعيد الساعات المكتبية للمرشد' : 'Advisor Office Hours & Counsel',
                    subtitle: isArabic ? 'إشعار فوري عند بدء الساعات المكتبية أو رد المرشد' : 'Notify when advisor responds or is on office duty',
                    value: _notifyAdvisorOfficeHours,
                    onChanged: (val) {
                      setState(() => _notifyAdvisorOfficeHours = val);
                      _savePreference('pref_notify_advisor', val);
                      _showPrefToast(isArabic ? 'تنبيهات المرشد الأكاديمي' : 'Advisor Alerts', val, isArabic);
                    },
                  ),
                  const Divider(height: 1),
                  _buildToggleTile(
                    icon: Icons.assignment_turned_in_outlined,
                    iconColor: const Color(0xFF16A34A),
                    bgColor: const Color(0xFFDCFCE7),
                    title: isArabic ? 'رصد درجات الامتحانات والكويزات' : 'Exam & Quiz Grade Publishing',
                    subtitle: isArabic ? 'تنبيه لحظي عند رصد أعمال السنة أو درجات الفاينال' : 'Instant alert when midterms or assignments are graded',
                    value: _notifyExamResults,
                    onChanged: (val) {
                      setState(() => _notifyExamResults = val);
                      _savePreference('pref_notify_exams', val);
                      _showPrefToast(isArabic ? 'إشعارات رصد الدرجات' : 'Grade Publishing Alerts', val, isArabic);
                    },
                  ),
                  const Divider(height: 1),
                  _buildToggleTile(
                    icon: Icons.event_busy_outlined,
                    iconColor: const Color(0xFFDC2626),
                    bgColor: const Color(0xFFFEE2E2),
                    title: isArabic ? 'مواعيد الحذف والإضافة والعبء الدراسي' : 'Add/Drop Deadlines & Credit Load',
                    subtitle: isArabic ? 'تذكير قبل غلق نافذة التسجيل الأكاديمي الفصلي' : 'Remind before course enrollment deadlines expire',
                    value: _notifyAddDropDeadlines,
                    onChanged: (val) {
                      setState(() => _notifyAddDropDeadlines = val);
                      _savePreference('pref_notify_deadlines', val);
                      _showPrefToast(isArabic ? 'تنبيهات مواعيد الحذف والإضافة' : 'Registration Deadlines Alerts', val, isArabic);
                    },
                  ),
                  const Divider(height: 1),
                  _buildToggleTile(
                    icon: Icons.trending_up_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    bgColor: const Color(0xFFF3E8FF),
                    title: isArabic ? 'توصيات المقررات الرافعة للمعدل (GPA Boosters)' : 'AI GPA Booster Recommendations',
                    subtitle: isArabic ? 'اقتراح مقررات اختيارية سهلة لرفع معدلك التراكمي' : 'Suggest strategic high-yield electives',
                    value: _notifyGpaBoosters,
                    onChanged: (val) {
                      setState(() => _notifyGpaBoosters = val);
                      _savePreference('pref_notify_boosters', val);
                      _showPrefToast(isArabic ? 'توصيات رافعات المعدل الذكية' : 'GPA Booster Recommendations', val, isArabic);
                    },
                  ),
                  const Divider(height: 1),
                  _buildToggleTile(
                    icon: Icons.warning_amber_rounded,
                    iconColor: const Color(0xFFD97706),
                    bgColor: const Color(0xFFFEF3C7),
                    title: isArabic ? 'إنذارات الغياب وتجاوز نسبة الـ 25%' : 'Absence Warning (25% Limit)',
                    subtitle: isArabic ? 'تنبيه تحذيري قبل الوصول لنسبة الحرمان من الامتحان' : 'Alert before reaching exam debarment thresholds',
                    value: _notifyAttendanceAlerts,
                    onChanged: (val) {
                      setState(() => _notifyAttendanceAlerts = val);
                      _savePreference('pref_notify_attendance', val);
                      _showPrefToast(isArabic ? 'إنذارات الغياب والحرمان' : 'Absence Warning Alerts', val, isArabic);
                    },
                  ),
                ]),
                const SizedBox(height: 20),

                // 5. Section: Privacy, Security & Data Management
                _buildSectionHeader(isArabic ? 'الأمان وإدارة البيانات' : 'SECURITY & DATA MANAGEMENT', isArabic),
                _buildCardWrapper([
                  ListTile(
                    leading: _buildIconBadge(Icons.lock_outline_rounded, const Color(0xFF0F172A), AppColors.surfaceSecondary),
                    title: Text(
                      isArabic ? 'تغيير كلمة المرور' : 'Change Password',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'تحديث كلمة المرور لحسابك في المنظومة فعلياً' : 'Update your real sign-in password',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => _showChangePasswordModal(context, isArabic),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _buildIconBadge(Icons.cleaning_services_rounded, const Color(0xFF0284C7), const Color(0xFFE0F2FE)),
                    title: Text(
                      isArabic ? 'تفريغ الذاكرة المؤقتة' : 'Clear Cache & Temp Data',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'تسريع التطبيق وتفريغ كاش الصور والذاكرة' : 'Purge image memory cache and reload fresh data',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => _clearAppCache(context, isArabic),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _buildIconBadge(Icons.restart_alt_rounded, const Color(0xFFDC2626), const Color(0xFFFEF2F2)),
                    title: Text(
                      isArabic ? 'تصفير السجل الأكاديمي والبدء من جديد' : 'Reset Academic Record',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.destructiveRed),
                    ),
                    subtitle: Text(
                      isArabic ? 'مسح المقررات المسجلة والبدء كطالب مستجد' : 'Clear all transcript records and restart setup',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => _showResetAccountDialog(context, isArabic, s),
                  ),
                ]),
                const SizedBox(height: 20),

                // 6. Section: Bylaws & Academic Guidelines
                _buildSectionHeader(isArabic ? 'لوائح الكلية والمساعدة' : 'FACULTY BYLAWS & SUPPORT', isArabic),
                _buildCardWrapper([
                  ListTile(
                    leading: _buildIconBadge(Icons.menu_book_rounded, const Color(0xFF059669), const Color(0xFFD1FAE5)),
                    title: Text(
                      isArabic ? 'دليل اللائحة ونظام الساعات المعتمدة' : 'Faculty Bylaws & Credit Hours Guide',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'قواعد التخرج والإنذارات الأكاديمية وحساب الـ GPA' : 'Graduation requirements, warnings, and grading rules',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => AcademixBylawsBottomSheet.show(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _buildIconBadge(Icons.info_outline_rounded, AppColors.primaryRoyalBlue, const Color(0xFFEFF6FF)),
                    title: Text(
                      isArabic ? 'عن مشروع Acadmix وفريق التطوير' : 'About Acadmix & Dev Team',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isArabic ? 'نظام تحليل الأداء والتوصيات الأكاديمية الذكية' : 'Graduation Project 2026 • Supervised by Prof. Dr. Ganna',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
                    onTap: () => context.push('/about'),
                  ),
                ]),
                const SizedBox(height: 28),

                // 7. Sign Out Button
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      backgroundColor: const Color(0xFFFEF2F2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _handleSignOut(context, s, isArabic),
                    icon: const Icon(Icons.logout_rounded, color: AppColors.destructiveRed, size: 18),
                    label: Text(
                      s.signOut,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.destructiveRed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Version Stamp
                Center(
                  child: Text(
                    isArabic
                        ? 'منظومة Acadmix الأكاديمية الذكية • إصدار v2.5.0\nكلية الدراسات التجارية ونظم المعلومات - Academix'
                        : 'Acadmix Academic Intelligence System • v2.5.0\nFaculty of Business Studies - Academix',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppColors.textLight, height: 1.5),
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

  void _showPrefToast(String title, bool val, bool isArabic) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          val
              ? (isArabic ? 'تم تفعيل $title 🔔' : '$title enabled 🔔')
              : (isArabic ? 'تم إيقاف $title 🔕' : '$title disabled 🔕'),
        ),
        duration: const Duration(milliseconds: 900),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isArabic) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: AppColors.textLight,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _buildCardWrapper(List<Widget> children) {
    return Material(
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _buildIconBadge(IconData icon, Color iconColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: _buildIconBadge(icon, iconColor, bgColor),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
      ),
      value: value,
      activeThumbColor: AppColors.primaryRoyalBlue,
      onChanged: onChanged,
    );
  }
}
