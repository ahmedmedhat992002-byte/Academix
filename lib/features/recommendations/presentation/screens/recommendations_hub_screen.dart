import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../academic_copilot/presentation/widgets/crowdsourced_notes_view.dart';
import '../../../academic_copilot/presentation/widgets/peer_matching_view.dart';
import '../../../academic_copilot/presentation/widgets/skill_tree_career_view.dart';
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
  final Set<String> _enrolledCourses = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategoryFilter = 'ALL'; // ALL, RETAKES, BOOSTERS, PROJECTS

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterCategoryModal(BuildContext context, AppStrings s) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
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
              s.isArabic ? 'تصفية التوصيات الأكاديمية' : 'Filter Recommendations',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildCategoryOption(ctx, 'ALL', s.isArabic ? 'جميع المقررات المقترحة' : 'All Recommended Courses', Icons.all_inclusive),
            _buildCategoryOption(ctx, 'RETAKES', s.isArabic ? 'أولوية مقررات الإعادة والرسوب' : 'Retake Priority Courses', Icons.warning_amber_rounded),
            _buildCategoryOption(ctx, 'BOOSTERS', s.isArabic ? 'المقررات الرافعة للمعدل (GPA Boosters)' : 'GPA Booster Electives', Icons.trending_up),
            _buildCategoryOption(ctx, 'PROJECTS', s.isArabic ? 'مشاريع التخرج والعملي' : 'Graduation Projects & Labs', Icons.assignment_outlined),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryOption(BuildContext ctx, String key, String label, IconData icon) {
    final isSelected = _selectedCategoryFilter == key;
    return ListTile(
      leading: Icon(icon, color: isSelected ? AppColors.primaryRoyalBlue : AppColors.textMuted),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppColors.primaryRoyalBlue : AppColors.textMain,
        ),
      ),
      trailing: isSelected ? const Icon(Icons.check, color: AppColors.primaryRoyalBlue, size: 20) : null,
      onTap: () {
        setState(() => _selectedCategoryFilter = key);
        Navigator.pop(ctx);
      },
    );
  }

  void _toggleEnrollment(String courseCode, String courseName, AppStrings s, [String rawCode = '']) {
    if (rawCode.isNotEmpty) {
      context.read<AcademicProfileCubit>().toggleCurrentTermCourse(rawCode);
    }
    setState(() {
      if (_enrolledCourses.contains(courseCode)) {
        _enrolledCourses.remove(courseCode);
      } else {
        _enrolledCourses.add(courseCode);
      }
    });

    final isEnrolled = _enrolledCourses.contains(courseCode) ||
        (rawCode.isNotEmpty &&
            context.read<AcademicProfileCubit>().state.currentTermCourseCodes.contains(rawCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEnrolled
              ? '$courseName: ${s.addedToPlan}'
              : '$courseName: ${s.cancel}',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isEnrolled ? AppColors.accentTeal : AppColors.textMain,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showCourseDetails(
    BuildContext context, {
    required String code,
    required String title,
    required String instructor,
    required String time,
    required String match,
    required String boost,
    required AppStrings s,
  }) {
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
                  code,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlueLight,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.accentTealLight,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                  ),
                  child: Text(
                    match,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentTeal,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$instructor • $time',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              s.isArabic ? 'تحليل التوصية الذكية' : 'AI Recommendation Rationale',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              s.isArabic
                  ? 'هذا المقرر يتوافق بشكل ممتاز مع مسارك في نظم معلومات الأعمال ويوفر فرصة رفع للمعدل التراكمي بمقدار $boost.'
                  : 'This elective course highly aligns with your Business Information Systems curriculum trajectory and gives a predicted GPA boost of $boost.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _toggleEnrollment(code, title, s);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryRoyalBlue,
                ),
                child: Text(
                  _enrolledCourses.contains(code) ? s.addedToPlan : s.addToSemesterPlan,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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

    return BlocBuilder<AcademicProfileCubit, AcademicProfileState>(
      builder: (context, profileState) {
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

                // 1. Search Box with Filter Icon
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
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
                      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textLight),
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchQuery.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear, size: 18, color: AppColors.textMuted),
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
                                    : const Color(0xFFF1F5F9),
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
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Filter Tabs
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
                  // Dynamic Recommendation List & Filtering
                  () {
                    final List<_RecommendationCardData> allCards = [
                      ...profileState.getFailedOrUnpassedCourses().map((course) => _RecommendationCardData(
                            rawCode: course.code,
                            matchBadge: s.isArabic ? 'أولوية 100%' : '100% Retake Priority',
                            matchColor: AppColors.destructiveRed,
                            matchBg: const Color(0xFFFEE2E2),
                            tag: s.isArabic ? 'إعادة مادة' : 'Retake Required',
                            tagColor: const Color(0xFF991B1B),
                            tagBg: const Color(0xFFFEE2E2),
                            courseCode: '${course.code} • ${course.credits} Credits',
                            title: course.localizedName(s.isArabic),
                            instructor: s.isArabic ? 'هيئة التدريس' : 'Faculty Instructor',
                            time: '9:00 AM',
                            boost: '+0.15 GPA Boost',
                            department: course.department,
                            isBooster: true,
                            isRetake: true,
                            alertText: s.isArabic
                                ? 'مقرر من سنوات سابقة يجب اجتيازه لمعادلة متطلبات التخرج'
                                : 'Unpassed course from previous term; mandatory for graduation audit.',
                          )),
                      _RecommendationCardData(
                        rawCode: 'MGT201',
                        matchBadge: '94% ${s.match}',
                        matchColor: AppColors.accentTeal,
                        matchBg: AppColors.accentTealLight,
                        tag: s.intermediate,
                        tagColor: AppColors.purpleTag,
                        tagBg: AppColors.purpleTagBg,
                        courseCode: 'BIS-402 • 3 Credits',
                        title: s.isArabic ? 'إدارة الموارد البشرية' : 'Human Resource Management',
                        instructor: s.isArabic ? 'د. محمود' : 'Dr. Mahmoud',
                        time: '10:00 AM',
                        boost: '+0.08 GPA Boost',
                        department: s.bisDepartment,
                        isBooster: false,
                      ),
                      _RecommendationCardData(
                        rawCode: 'MGT202',
                        matchBadge: '91% ${s.match}',
                        matchColor: AppColors.accentTeal,
                        matchBg: AppColors.accentTealLight,
                        tag: s.advanced,
                        tagColor: AppColors.purpleTag,
                        tagBg: AppColors.purpleTagBg,
                        courseCode: 'BIS-405 • 3 Credits',
                        title: s.isArabic ? 'إدارة الإنتاج والعمليات' : 'Production and Operation management',
                        instructor: s.isArabic ? 'أ.د. هاني' : 'Prof. Hany',
                        time: '2:00 PM',
                        boost: '+0.06 GPA Boost',
                        department: s.bisDepartment,
                        isBooster: false,
                      ),
                      _RecommendationCardData(
                        rawCode: 'PRJ401',
                        matchBadge: 'GPA Booster • 80% ${s.match}',
                        matchColor: const Color(0xFFB45309),
                        matchBg: const Color(0xFFFEF3C7),
                        tag: s.project,
                        tagColor: const Color(0xFF166534),
                        tagBg: const Color(0xFFDCFCE7),
                        courseCode: 'PRJ401 • 3 Credits',
                        title: s.isArabic ? 'مشروع التخرج - 1' : 'Graduation Project-1',
                        instructor: s.isArabic ? 'د. سارة' : 'Dr. Sarah',
                        time: '1:30 PM',
                        boost: '+0.10 GPA Boost',
                        department: s.bisDepartment,
                        isBooster: true,
                        alertText: s.mathAlertSolution,
                      ),
                    ];

                    var displayedCards = allCards;
                    if (_selectedCategoryFilter == 'RETAKES') {
                      displayedCards = displayedCards.where((c) => c.isRetake).toList();
                    } else if (_selectedCategoryFilter == 'BOOSTERS') {
                      displayedCards = displayedCards.where((c) => c.isBooster).toList();
                    } else if (_selectedCategoryFilter == 'PROJECTS') {
                      displayedCards = displayedCards.where((c) => c.tag == s.project || c.rawCode.startsWith('PRJ')).toList();
                    }

                    if (_searchQuery.isNotEmpty) {
                      displayedCards = displayedCards.where((c) =>
                        c.title.toLowerCase().contains(_searchQuery) ||
                        c.courseCode.toLowerCase().contains(_searchQuery) ||
                        c.rawCode.toLowerCase().contains(_searchQuery) ||
                        c.department.toLowerCase().contains(_searchQuery)
                      ).toList();
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Active Filter Badge if filtered
                        if (_selectedCategoryFilter != 'ALL' || _searchQuery.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.filter_list, size: 16, color: AppColors.primaryRoyalBlue),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    s.isArabic
                                        ? 'تمت التصفية: ${_searchQuery.isNotEmpty ? "بحث عن: $_searchQuery" : ""} ${_selectedCategoryFilter != "ALL" ? "[فئة: $_selectedCategoryFilter]" : ""}'
                                        : 'Filtered: ${_searchQuery.isNotEmpty ? "Query: $_searchQuery" : ""} ${_selectedCategoryFilter != "ALL" ? "[$_selectedCategoryFilter]" : ""}',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.primaryRoyalBlue, fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _searchController.clear();
                                      _searchQuery = '';
                                      _selectedCategoryFilter = 'ALL';
                                    });
                                  },
                                  child: const Icon(Icons.close, size: 16, color: AppColors.primaryRoyalBlue),
                                ),
                              ],
                            ),
                          ),

                        if (profileState.passedCoursesWithGrades.isEmpty && profileState.currentTermCourseCodes.isEmpty && _searchQuery.isEmpty)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, size: 18, color: AppColors.primaryRoyalBlue),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.isArabic
                                        ? 'توصيات عامة مقترحة من الكلية • أكمل إعداد سجلك الأكاديمي لتخصيص التوصيات بدقة حسب مستواك.'
                                        : 'Sample recommended electives • Complete your academic setup to personalize recommendations based on your performance.',
                                    style: const TextStyle(fontSize: 11, color: AppColors.primaryRoyalBlue, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        if (displayedCards.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.search_off_rounded, size: 44, color: AppColors.textMuted),
                                const SizedBox(height: 10),
                                Text(
                                  s.isArabic ? 'لم يتم العثور على مقررات مطابقة للبحث' : 'No courses matching search',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain),
                                ),
                                const SizedBox(height: 6),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _searchController.clear();
                                      _searchQuery = '';
                                      _selectedCategoryFilter = 'ALL';
                                    });
                                  },
                                  child: Text(s.isArabic ? 'إلغاء التصفية وإظهار الكل' : 'Clear search and show all'),
                                ),
                              ],
                            ),
                          )
                        else
                          ...displayedCards.map((card) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: _buildRecommendationCard(
                                s: s,
                                profileState: profileState,
                                rawCode: card.rawCode,
                                matchBadge: card.matchBadge,
                                matchColor: card.matchColor,
                                matchBg: card.matchBg,
                                tag: card.tag,
                                tagColor: card.tagColor,
                                tagBg: card.tagBg,
                                courseCode: card.courseCode,
                                title: card.title,
                                instructor: card.instructor,
                                time: card.time,
                                boost: card.boost,
                                department: card.department,
                                isBooster: card.isBooster,
                                alertText: card.alertText,
                              ),
                            );
                          }),
                        const SizedBox(height: 16),
                      ],
                    );
                  }(),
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
              onTap: () {
                setState(() {
                  _selectedFilterIndex = index;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryRoyalBlue : Colors.white,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryRoyalBlue : AppColors.borderSubtle,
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

  Widget _buildRecommendationCard({
    required AppStrings s,
    required AcademicProfileState profileState,
    required String rawCode,
    required String matchBadge,
    required Color matchColor,
    required Color matchBg,
    required String tag,
    required Color tagColor,
    required Color tagBg,
    required String courseCode,
    required String title,
    required String instructor,
    required String time,
    required String boost,
    required String department,
    required bool isBooster,
    String? alertText,
  }) {
    final isEnrolled = _enrolledCourses.contains(courseCode) ||
        profileState.currentTermCourseCodes.contains(rawCode);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(
          color: isBooster ? const Color(0xFFFDE68A) : AppColors.borderSubtle,
          width: isBooster ? 1.5 : 1,
        ),
        boxShadow: AppDimensions.cardShadow,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Badges
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            spacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: matchBg,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  matchBadge,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: matchColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tagBg,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: tagColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Course Code
          Text(
            courseCode,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryBlueLight,
            ),
          ),
          const SizedBox(height: 2),

          // Course Title
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 4),

          // Instructor & Time
          Text(
            '$instructor • $time',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),

          // Predicted boost & Department
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Predicted: $boost',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentTeal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                department,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),

          // Optional Warning/Booster Alert Banner
          if (alertText != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                alertText,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Action Buttons: "+ Add to Semester Plan" and "Info"
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    onPressed: () => _toggleEnrollment(courseCode, title, s, rawCode),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isEnrolled
                          ? AppColors.accentTeal
                          : isBooster
                              ? const Color(0xFF0F766E)
                              : AppColors.primaryNavyDeep,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      isEnrolled
                          ? s.addedToPlan
                          : isBooster
                              ? s.strategicEnrollRecommended
                              : s.addToSemesterPlan,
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
                  onPressed: () => _showCourseDetails(
                    context,
                    code: courseCode,
                    title: title,
                    instructor: instructor,
                    time: time,
                    match: matchBadge,
                    boost: boost,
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

class _RecommendationCardData {
  final String rawCode;
  final String matchBadge;
  final Color matchColor;
  final Color matchBg;
  final String tag;
  final Color tagColor;
  final Color tagBg;
  final String courseCode;
  final String title;
  final String instructor;
  final String time;
  final String boost;
  final String department;
  final bool isBooster;
  final String? alertText;
  final bool isRetake;

  _RecommendationCardData({
    required this.rawCode,
    required this.matchBadge,
    required this.matchColor,
    required this.matchBg,
    required this.tag,
    required this.tagColor,
    required this.tagBg,
    required this.courseCode,
    required this.title,
    required this.instructor,
    required this.time,
    required this.boost,
    required this.department,
    required this.isBooster,
    this.alertText,
    this.isRetake = false,
  });
}

