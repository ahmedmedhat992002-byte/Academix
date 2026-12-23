import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/registration/registration_policy.dart';
import '../../../../core/services/university_database_service.dart';
import '../../../../core/utils/friendly_error.dart';
import '../../../academic_copilot/presentation/widgets/crowdsourced_notes_view.dart';
import '../../../academic_copilot/presentation/widgets/peer_matching_view.dart';
import '../../../academic_copilot/presentation/widgets/skill_tree_career_view.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class AcademicRecommendationsHubScreen extends StatefulWidget {
  const AcademicRecommendationsHubScreen({super.key});

  @override
  State<AcademicRecommendationsHubScreen> createState() =>
      _AcademicRecommendationsHubScreenState();
}

class _AcademicRecommendationsHubScreenState
    extends State<AcademicRecommendationsHubScreen> {
  int _selectedFilterIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategoryFilter = 'ALL'; // ALL, RETAKES, CURRENT, SELECTED
  Map<String, bool> _sectionStatuses = const {};
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadSectionStatuses();
  }

  Future<void> _loadSectionStatuses() async {
    try {
      final statuses =
          await UniversityDatabaseService.instance.getCourseSectionStatuses();
      if (mounted) {
        setState(() => _sectionStatuses = statuses);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterCategoryModal(BuildContext context, AppStrings s) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusModal),
          ),
        ),
        padding: const EdgeInsets.all(20),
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
            Text(
              s.isArabic
                  ? 'تصفية المقررات المؤهلة'
                  : 'Filter Eligible Courses',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildCategoryOption(
              ctx,
              'ALL',
              s.isArabic ? 'جميع المقررات المؤهلة' : 'All Eligible Courses',
              Icons.all_inclusive,
            ),
            _buildCategoryOption(
              ctx,
              'RETAKES',
              s.isArabic
                  ? 'مقررات سابقة متبقية / إعادة'
                  : 'Earlier Term & Retake Courses',
              Icons.warning_amber_rounded,
            ),
            _buildCategoryOption(
              ctx,
              'CURRENT',
              s.isArabic ? 'مقررات الفصل الحالي' : 'Designated Current Term',
              Icons.school_outlined,
            ),
            _buildCategoryOption(
              ctx,
              'SELECTED',
              s.isArabic ? 'المقررات المختارة في خطتي' : 'Selected in My Plan',
              Icons.check_circle_outline,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryOption(
    BuildContext ctx,
    String key,
    String label,
    IconData icon,
  ) {
    final isSelected = _selectedCategoryFilter == key;
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? AppColors.primaryRoyalBlue : AppColors.textMuted,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppColors.primaryRoyalBlue : AppColors.textMain,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check, color: AppColors.primaryRoyalBlue, size: 20)
          : null,
      onTap: () {
        setState(() => _selectedCategoryFilter = key);
        Navigator.pop(ctx);
      },
    );
  }

  void _toggleEnrollment(
    AcademicCourse course,
    AppStrings s,
    AcademicProfileState profileState,
  ) {
    if (!profileState.canSelfRegister) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.isArabic
                ? 'التسجيل مقفل حالياً أو تتولى الإدارة تسجيل الفرقة الأولى.'
                : 'Registration is locked or Admin-managed for first year.',
          ),
        ),
      );
      return;
    }
    final isClosed = _sectionStatuses[course.code] == false;
    final alreadyAdded =
        profileState.currentTermCourseCodes.contains(course.code);
    if (!alreadyAdded && isClosed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.isArabic
                ? 'شعبة المقرر ${course.code} مغلقة حالياً من قِبل الإدارة.'
                : 'Course section ${course.code} is currently closed by Admin.',
          ),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
      return;
    }

    context.read<AcademicProfileCubit>().toggleCurrentTermCourse(course.code);
    final nowSelected = !alreadyAdded;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nowSelected
              ? '${course.localizedName(s.isArabic)}: ${s.addedToPlan}'
              : '${course.localizedName(s.isArabic)}: ${s.cancel}',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: nowSelected ? AppColors.accentTeal : AppColors.textMain,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitPlanToAdvisor(bool ar) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await context.read<AcademicProfileCubit>().completeSetup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ar
                ? 'تم حفظ وإرسال خطة المقررات للمرشد الأكاديمي بنجاح 🟢'
                : 'Semester plan saved and submitted to advisor 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e is FormatException ? e.message : friendlyError(e)),
          backgroundColor: AppColors.destructiveRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showCourseDetails(
    BuildContext context, {
    required AcademicCourse course,
    required AcademicProfileState profileState,
    required bool isCarryOver,
    required AppStrings s,
  }) {
    final ar = s.isArabic;
    final isEnrolled = profileState.currentTermCourseCodes.contains(course.code);
    final isClosed = _sectionStatuses[course.code] == false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusModal),
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
                Text(
                  '${course.code} • ${course.credits} ${ar ? 'ساعات معتمدة' : 'Credits'}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlueLight,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isCarryOver
                        ? const Color(0xFFFEE2E2)
                        : AppColors.accentTealLight,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusPill,
                    ),
                  ),
                  child: Text(
                    isCarryOver
                        ? (ar ? 'متبقي من فصل سابق' : 'Earlier Term')
                        : (ar ? 'خطة الفصل الحالي' : 'Current Term'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isCarryOver
                          ? AppColors.destructiveRed
                          : AppColors.accentTeal,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              course.localizedName(ar),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${course.department} • ${course.category}',
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Text(
              '${ar ? 'المتطلبات السابقة:' : 'Prerequisites:'} '
              '${course.prerequisites.isEmpty ? (ar ? 'لا يوجد' : 'None') : course.prerequisites.join(', ')}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textMain),
            ),
            if (isClosed) ...[
              const SizedBox(height: 10),
              Text(
                ar
                    ? 'تنبيه: شعبة هذا المقرر مغلقة حالياً من قِبل الإدارة.'
                    : 'Notice: This course section is currently closed by Admin.',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.destructiveRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                key: ValueKey('details-enroll-${course.code}'),
                onPressed: profileState.canSelfRegister && (!isClosed || isEnrolled)
                    ? () {
                        Navigator.pop(ctx);
                        _toggleEnrollment(course, s, profileState);
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isEnrolled
                      ? AppColors.accentTeal
                      : AppColors.primaryRoyalBlue,
                ),
                child: Text(
                  isEnrolled ? s.addedToPlan : s.addToSemesterPlan,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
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
    final ar = s.isArabic;

    return BlocBuilder<AcademicProfileCubit, AcademicProfileState>(
      builder: (context, profileState) {
        final eligible = profileState.eligibleTermCourses;
        final designatedCodes =
            profileState.designatedTermCourses.map((c) => c.code).toSet();
        final failedCodes =
            profileState.getFailedOrUnpassedCourses().map((c) => c.code).toSet();

        var displayedCourses = eligible;
        if (_selectedCategoryFilter == 'RETAKES') {
          displayedCourses = displayedCourses
              .where((c) => !designatedCodes.contains(c.code))
              .toList();
        } else if (_selectedCategoryFilter == 'CURRENT') {
          displayedCourses = displayedCourses
              .where((c) => designatedCodes.contains(c.code))
              .toList();
        } else if (_selectedCategoryFilter == 'SELECTED') {
          displayedCourses = displayedCourses
              .where((c) => profileState.currentTermCourseCodes.contains(c.code))
              .toList();
        }

        if (_searchQuery.isNotEmpty) {
          displayedCourses = displayedCourses.where((c) {
            return c.code.toLowerCase().contains(_searchQuery) ||
                c.nameEn.toLowerCase().contains(_searchQuery) ||
                c.nameAr.toLowerCase().contains(_searchQuery) ||
                c.department.toLowerCase().contains(_searchQuery);
          }).toList();
        }

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.scaffoldBackground,
            elevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.aiCurricularEngine,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryBlueLight,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.recommendationsHub,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
              ],
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.screenMarginHorizontal,
              vertical: 8.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.recommendationsSubtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),

                // Search Box with Filter Icon
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusInput,
                    ),
                    border: Border.all(color: AppColors.borderSubtle),
                    boxShadow: AppDimensions.cardShadow,
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val.trim().toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: s.searchElectivesHint,
                      hintStyle: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textLight,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchQuery.isNotEmpty)
                            IconButton(
                              icon: const Icon(
                                Icons.clear,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery = '';
                                });
                              },
                            ),
                          GestureDetector(
                            onTap: () => _showFilterCategoryModal(context, s),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: _selectedCategoryFilter != 'ALL'
                                    ? AppColors.primaryRoyalBlue
                                    : AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.tune,
                                size: 18,
                                color: _selectedCategoryFilter != 'ALL'
                                    ? Colors.white
                                    : AppColors.primaryRoyalBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Filter Tabs
                _buildFilterTabs(s),
                const SizedBox(height: 16),

                if (_selectedFilterIndex == 1)
                  const SkillTreeCareerView()
                else if (_selectedFilterIndex == 2) ...[
                  const CrowdsourcedNotesView(),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 14),
                  const PeerMatchingView(),
                  const SizedBox(height: 20),
                ] else ...[
                  // Shared plan summary + Submit to Advisor action
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${profileState.academicYear} • ${ar ? 'الترم' : 'Term'} ${profileState.currentSemesterNumber} • ${profileState.currentTermCredits} Cr',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryNavyDeep,
                                ),
                              ),
                            ),
                            Text(
                              RegistrationPolicy.statusValue(
                                profileState.registrationStatus,
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryRoyalBlue,
                              ),
                            ),
                          ],
                        ),
                        if (!profileState.canSelfRegister) ...[
                          const SizedBox(height: 6),
                          Text(
                            profileState.isFirstYear
                                ? (ar
                                    ? 'تسجيل مقررات الفرقة الأولى يتم بواسطة إدارة الكلية.'
                                    : 'First-year course registration is managed by Admin.')
                                : (ar
                                    ? 'خطة الترم مرسلة أو معتمدة حالياً (للعرض فقط).'
                                    : 'Current semester plan is submitted/locked (view-only).'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: _submitting
                                ? null
                                : () => _submitPlanToAdvisor(ar),
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: Text(
                              ar
                                  ? 'حفظ وإرسال الخطة للمرشد الأكاديمي'
                                  : 'Save & Submit Plan to Advisor',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (profileState.isSummer)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusCard,
                        ),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        ar
                            ? 'مقررات الفصل الصيفي غير متاحة حتى يتم نشر الجدول الرسمي من الكلية.'
                            : 'Summer term offerings are unavailable until published by the university.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    )
                  else if (displayedCourses.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusCard,
                        ),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.search_off_rounded,
                            size: 44,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            ar
                                ? 'لا توجد مقررات مؤهلة مطابقة'
                                : 'No matching eligible courses',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textMain,
                            ),
                          ),
                          if (_selectedCategoryFilter != 'ALL' ||
                              _searchQuery.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery = '';
                                  _selectedCategoryFilter = 'ALL';
                                });
                              },
                              child: Text(
                                ar
                                    ? 'إلغاء التصفية وإظهار الكل'
                                    : 'Clear search and show all',
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    ...displayedCourses.map((course) {
                      final isCarryOver = !designatedCodes.contains(course.code);
                      final isRetake = failedCodes.contains(course.code);
                      final isClosed = _sectionStatuses[course.code] == false;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: _buildCourseCard(
                          s: s,
                          profileState: profileState,
                          course: course,
                          isCarryOver: isCarryOver,
                          isRetake: isRetake,
                          isClosed: isClosed,
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterTabs(AppStrings s) {
    final filters = [
      s.electiveCoursesTab,
      s.careerTracksTab,
      s.resourcesTab,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(filters.length, (index) {
          final isSelected = _selectedFilterIndex == index;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilterIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryRoyalBlue : Colors.white,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryRoyalBlue
                        : AppColors.borderSubtle,
                  ),
                  boxShadow: isSelected
                      ? [
                          const BoxShadow(
                            color: Color(0x201E3A8A),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  filters[index],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textMain,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCourseCard({
    required AppStrings s,
    required AcademicProfileState profileState,
    required AcademicCourse course,
    required bool isCarryOver,
    required bool isRetake,
    required bool isClosed,
  }) {
    final ar = s.isArabic;
    final isEnrolled =
        profileState.currentTermCourseCodes.contains(course.code);

    return Container(
      key: ValueKey('recommendation-${course.code}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(
          color: isRetake
              ? const Color(0xFFFDE68A)
              : isEnrolled
              ? AppColors.accentTeal
              : AppColors.borderSubtle,
          width: (isRetake || isEnrolled) ? 1.5 : 1,
        ),
        boxShadow: AppDimensions.cardShadow,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            spacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isCarryOver
                      ? const Color(0xFFFEE2E2)
                      : AppColors.accentTealLight,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  isRetake
                      ? (ar ? 'إعادة مطلوبة' : 'Retake Required')
                      : isCarryOver
                      ? (ar ? 'متبقية من فصل سابق' : 'Earlier Term')
                      : (ar ? 'مقرر مؤهل للفصل' : 'Eligible Course'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isCarryOver
                        ? AppColors.destructiveRed
                        : AppColors.accentTeal,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isClosed
                      ? const Color(0xFFFEE2E2)
                      : AppColors.purpleTagBg,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  isClosed
                      ? (ar ? 'شعبة مغلقة' : 'Section Closed')
                      : course.category,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isClosed
                        ? AppColors.destructiveRed
                        : AppColors.purpleTag,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${course.code} • ${course.credits} ${ar ? 'ساعات معتمدة' : 'Credits'}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryBlueLight,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            course.localizedName(ar),
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  course.prerequisites.isEmpty
                      ? (ar ? 'بدون متطلب سابق' : 'No prerequisites')
                      : '${ar ? 'المتطلبات:' : 'Prereqs:'} ${course.prerequisites.join(', ')}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                course.department,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    key: ValueKey('enroll-${course.code}'),
                    onPressed: profileState.canSelfRegister && (!isClosed || isEnrolled)
                        ? () => _toggleEnrollment(course, s, profileState)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isEnrolled
                          ? AppColors.accentTeal
                          : AppColors.primaryNavyDeep,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      isEnrolled ? s.addedToPlan : s.addToSemesterPlan,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 38,
                child: OutlinedButton(
                  key: ValueKey('info-${course.code}'),
                  onPressed: () => _showCourseDetails(
                    context,
                    course: course,
                    profileState: profileState,
                    isCarryOver: isCarryOver,
                    s: s,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    s.info,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
