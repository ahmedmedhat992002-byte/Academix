import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/academic_copilot_data.dart';

class SkillTreeCareerView extends StatefulWidget {
  const SkillTreeCareerView({super.key});

  @override
  State<SkillTreeCareerView> createState() => _SkillTreeCareerViewState();
}

class _SkillTreeCareerViewState extends State<SkillTreeCareerView> {
  int _selectedProfileIndex = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final profiles = AcademicCopilotRepository.careerProfiles;
    final selectedProfile = profiles[_selectedProfileIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header Banner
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
                          ? 'شجرة المهارات وتحليل الفجوة الوظيفية'
                          : 'Skill-Tree & Career Market Gap',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                s.isArabic
                  ? 'قارن دراستك في كلية الإدارة ونظم المعلومات بمتطلبات سوق العمل، وتعلّم الفجوة عبر كبسولات تعليمية مركزة (Micro-Topics).'
                  : 'Compare EELU coursework against market job descriptions, and bridge skill gaps with bite-sized micro-topics.',
                style: const TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Career Selector Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(profiles.length, (index) {
              final item = profiles[index];
              final isSelected = _selectedProfileIndex == index;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text('${item.icon} ${s.isArabic ? item.titleAr : item.titleEn}'),
                  selected: isSelected,
                  selectedColor: AppColors.primaryRoyalBlue,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textMain,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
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
                  backgroundColor: const Color(0xFFF1F5F9),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentTeal),
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                s.isArabic
                    ? 'الكلية تغطي ${(selectedProfile.collegeCoveragePercent * 100).toInt()}% من الأساسيات العلمية، والـ ${( (1 - selectedProfile.collegeCoveragePercent) * 100 ).toInt()}% الباقية مهارات عملية من مصادر خارجية.'
                    : 'College covers ${(selectedProfile.collegeCoveragePercent * 100).toInt()}% of academic foundations. The remaining ${( (1 - selectedProfile.collegeCoveragePercent) * 100 ).toInt()}% is acquired through practical industry micro-topics.',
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
                            s.isArabic ? 'تغطيه موادك' : 'Covered in EELU',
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
        const SizedBox(height: 16),

        // Recommended Micro-Topics
        Row(
          children: [
            const Icon(Icons.electric_bolt_rounded, size: 18, color: AppColors.primaryRoyalBlue),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                s.isArabic
                    ? 'ترشيحات الكبسولات السريعة (Micro-Topics 15-25 دقيقة)'
                    : 'Targeted Micro-Topics (15-25 Mins)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...selectedProfile.recommendedMicroTopics.map((micro) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
              border: Border.all(color: AppColors.borderSubtle),
              boxShadow: AppDimensions.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.accentTealLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    micro.type == 'Video'
                        ? Icons.play_circle_outline
                        : micro.type == 'Lab'
                            ? Icons.terminal
                            : Icons.article_outlined,
                    color: AppColors.accentTeal,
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
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '⏱️ ${micro.durationMinutes} min',
                              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              micro.platform,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryRoyalBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.textMuted),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          s.isArabic
                              ? 'تم حفظ الكبسولة في قائمة المذاكرة الذكية: ${micro.targetSkill}'
                              : 'Saved to Smart Study list: ${micro.targetSkill}',
                        ),
                        backgroundColor: AppColors.primaryRoyalBlue,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
