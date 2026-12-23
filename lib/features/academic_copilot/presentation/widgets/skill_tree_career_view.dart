import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/academic_copilot_data.dart';

class SkillTreeCareerView extends StatefulWidget {
  const SkillTreeCareerView({super.key});

  @override
  State<SkillTreeCareerView> createState() => _SkillTreeCareerViewState();
}

class _SkillTreeCareerViewState extends State<SkillTreeCareerView> {
  int _selectedProfileIndex = 0;

  Future<void> _launchCourseUrl(BuildContext context, String url, String courseTitle, bool isArabic) async {
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم فتح الرابط في المتصفح: $courseTitle'
                  : 'Opening course: $courseTitle',
            ),
            backgroundColor: AppColors.primaryRoyalBlue,
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic ? 'رابط الكورس: $url' : 'Course URL: $url',
            ),
            backgroundColor: AppColors.primaryRoyalBlue,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final studentMajor = context.watch<AcademicProfileCubit>().state.majorDepartment;
    final allProfiles = AcademicCopilotRepository.careerProfiles;

    // Prioritize and filter profiles matching the student's registered major
    final majorProfiles = allProfiles.where((p) => p.department == studentMajor).toList();
    final otherProfiles = allProfiles.where((p) => p.department != studentMajor).toList();
    final profiles = majorProfiles.isNotEmpty ? [...majorProfiles, ...otherProfiles] : allProfiles;

    final safeIndex = (_selectedProfileIndex < profiles.length) ? _selectedProfileIndex : 0;
    final selectedProfile = profiles[safeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header Banner with Active Major Indicator
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryNavyDeep, AppColors.primaryRoyalBlue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            boxShadow: AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.account_tree_outlined, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.isArabic
                          ? 'شجرة المهارات ومسارات الوظائف والكورسات'
                          : 'Skill-Tree & Career Market Gap',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                    ),
                    child: Text(
                      studentMajor.isNotEmpty ? studentMajor : 'MIS',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                s.isArabic
                    ? 'كورسات حقيقية ومسارات وظيفية من يوتيوب ومنصات التعليم العالمية مخصصة لتخصصك الحالي ($studentMajor) لتأهيلك لسوق العمل مباشرة.'
                    : 'Real online courses & YouTube playlists tailored to your current major ($studentMajor) to bridge market skill gaps.',
                style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Career Selector Chips with Major Tag
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(profiles.length, (index) {
              final item = profiles[index];
              final isSelected = safeIndex == index;
              final isCurrentMajor = item.department == studentMajor;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  avatar: isCurrentMajor
                      ? const Icon(Icons.stars_rounded, size: 16, color: Color(0xFFEAB308))
                      : null,
                  label: Text(
                    '${item.icon} ${s.isArabic ? item.titleAr : item.titleEn}${isCurrentMajor ? (s.isArabic ? " (تخصصك)" : " (Major)") : ""}',
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primaryRoyalBlue,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textMain,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 11.5,
                  ),
                  backgroundColor: Colors.white,
                  onSelected: (val) {
                    if (val) setState(() => _selectedProfileIndex = index);
                  },
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),

        // Coverage Percentage Card
        Container(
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
                      s.isArabic ? 'نسبة تغطية مواد الكلية للوظيفة' : 'Curriculum Coverage Ratio',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accentTealLight,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                    ),
                    child: Text(
                      '${(selectedProfile.collegeCoveragePercent * 100).toInt()}% ${s.isArabic ? "مكتمل" : "Covered"}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentTeal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: selectedProfile.collegeCoveragePercent,
                  backgroundColor: AppColors.surfaceSecondary,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentTeal),
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                s.isArabic
                    ? 'تغطي مقررات الكلية ${(selectedProfile.collegeCoveragePercent * 100).toInt()}% من الأساسيات الأكاديمية، والـ ${( (1 - selectedProfile.collegeCoveragePercent) * 100 ).toInt()}% الباقية مهارات عملية من الكورسات المرفقة أدناه.'
                    : 'College covers ${(selectedProfile.collegeCoveragePercent * 100).toInt()}% of academic foundations. The remaining ${( (1 - selectedProfile.collegeCoveragePercent) * 100 ).toInt()}% is bridged through the real courses below.',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Covered Skills vs Market Gap Grid
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // College Covered
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF16A34A)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            s.isArabic ? 'تغطيه موادك في Academix' : 'Covered in Academix',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF15803D),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...selectedProfile.collegeCoveredSkills.map(
                      (skill) => Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Text(
                          '• $skill',
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF166534), height: 1.3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Market Gap
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.bolt_outlined, size: 16, color: Color(0xFFD97706)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            s.isArabic ? 'فجوة السوق المطلوبة' : 'Market Gap Needed',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB45309),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...selectedProfile.marketGapSkills.map(
                      (gap) => Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Text(
                          '⚡ $gap',
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF92400E), height: 1.3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Recommended Real Online Courses & YouTube Tutorials
        Row(
          children: [
            const Icon(Icons.ondemand_video_rounded, size: 20, color: Color(0xFFDC2626)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                s.isArabic
                    ? 'كورسات يوتيوب وروابط تعليمية حقيقية معتمدة'
                    : 'Real YouTube & Online Courses for This Career',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...selectedProfile.recommendedMicroTopics.map((micro) {
          final isYouTube = micro.type == 'YouTube' || micro.url.contains('youtube.com');

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isYouTube ? const Color(0xFFFEE2E2) : AppColors.accentTealLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isYouTube
                            ? Icons.play_arrow_rounded
                            : micro.type == 'Course'
                                ? Icons.school_rounded
                                : Icons.open_in_new_rounded,
                        color: isYouTube ? const Color(0xFFDC2626) : AppColors.accentTeal,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.isArabic ? micro.titleAr : micro.titleEn,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: isYouTube ? const Color(0xFFFEF2F2) : const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: isYouTube ? const Color(0xFFFECACA) : const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 160),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isYouTube ? Icons.video_collection_outlined : Icons.public,
                                        size: 11,
                                        color: isYouTube ? const Color(0xFFDC2626) : AppColors.primaryRoyalBlue,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          micro.platform,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: isYouTube ? const Color(0xFFDC2626) : AppColors.primaryRoyalBlue,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSecondary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '⏱️ ${micro.durationMinutes} min',
                                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Skill Target Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBackground,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.bolt_rounded, size: 14, color: AppColors.warningAmber),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${s.isArabic ? "المهارة المكتسبة:" : "Skill Gain:"} ${micro.targetSkill}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Action Buttons: Watch on YouTube / Open link
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: () => _launchCourseUrl(
                      context,
                      micro.url,
                      s.isArabic ? micro.titleAr : micro.titleEn,
                      s.isArabic,
                    ),
                    icon: Icon(
                      isYouTube ? Icons.smart_display_rounded : Icons.launch_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      isYouTube
                          ? (s.isArabic ? 'مشاهدة الكورس على YouTube مجاناً' : 'Watch Free on YouTube')
                          : (s.isArabic ? 'فتح الكورس على المنصة التعليمية' : 'Open Course Link'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isYouTube ? const Color(0xFFDC2626) : AppColors.primaryRoyalBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
