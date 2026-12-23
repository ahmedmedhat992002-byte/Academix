import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/course_success_predictor_service.dart';

class CourseSuccessPredictorModal extends StatefulWidget {
  final AcademicProfileState profileState;
  final String? initialCourseCode;

  const CourseSuccessPredictorModal({
    super.key,
    required this.profileState,
    this.initialCourseCode,
  });

  static void show(
    BuildContext context, {
    required AcademicProfileState profileState,
    String? initialCourseCode,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CourseSuccessPredictorModal(
        profileState: profileState,
        initialCourseCode: initialCourseCode,
      ),
    );
  }

  @override
  State<CourseSuccessPredictorModal> createState() =>
      _CourseSuccessPredictorModalState();
}

class _CourseSuccessPredictorModalState
    extends State<CourseSuccessPredictorModal> {
  late String _selectedCourse;

  @override
  void initState() {
    super.initState();
    final enrolled = widget.profileState.approvedTermCourseCodes.toList();
    if (widget.initialCourseCode != null &&
        widget.initialCourseCode!.isNotEmpty) {
      _selectedCourse = widget.initialCourseCode!;
    } else if (enrolled.isNotEmpty) {
      _selectedCourse = enrolled.first;
    } else {
      _selectedCourse = 'CS301';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final enrolled = widget.profileState.approvedTermCourseCodes.toList();

    final prediction = CourseSuccessPredictorService.instance.predict(
      courseCode: _selectedCourse,
      profile: widget.profileState,
      isArabic: isArabic,
    );

    final score = prediction.probabilityPercent;
    final scoreColor = score >= 80
        ? AppColors.emeraldGreen
        : score >= 65
            ? AppColors.primaryRoyalBlue
            : AppColors.warningAmber;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusModal),
        ),
      ),
      padding: const EdgeInsets.all(20),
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
            const SizedBox(height: 14),

            // Title & Icon
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.online_prediction_rounded,
                    color: AppColors.primaryRoyalBlue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? 'مؤشر استشاري تقديري للنجاح'
                            : 'ML Course Success Predictor',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMain,
                        ),
                      ),
                      Text(
                        isArabic
                            ? 'تقدير استرشادي فقط — ليس نتيجة رسمية ولا ضمانًا للدرجة'
                            : 'Predicts course mastery based on prior prerequisite performance',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Course Selector Dropdown
            if (enrolled.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: enrolled.contains(_selectedCourse)
                        ? _selectedCourse
                        : enrolled.first,
                    items: enrolled.map((code) {
                      return DropdownMenuItem(
                        value: code,
                        child: Text(
                          '$code - مقرر الترم الحالي',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCourse = v);
                    },
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Big Score Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    scoreColor.withValues(alpha: 0.1),
                    Colors.white,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scoreColor.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$score%',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: scoreColor,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    isArabic
                        ? 'احتمالية التفوق واجتياز المقرر بتقدير مرتفع'
                        : 'Course Mastery & High Pass Probability',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: scoreColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFFBFDBFE),
                          ),
                        ),
                        child: Text(
                          isArabic
                              ? 'التقدير المتوقع: ${prediction.predictedGrade}'
                              : 'Projected Grade: ${prediction.predictedGrade}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryRoyalBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isArabic
                              ? 'مستوى الثقة التقديري: ${prediction.confidenceLevel}'
                              : 'Estimated confidence: ${prediction.confidenceLevel}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Feature Importance Breakdown
            Text(
              isArabic
                  ? 'العوامل المؤثرة في التنبؤ (Feature Importance):'
                  : 'Key Predictive Drivers (Feature Importance):',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 8),
            ...prediction.factors.map((factor) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: factor.isPositive
                      ? const Color(0xFFF0FDF4)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: factor.isPositive
                        ? const Color(0xFFBBF7D0)
                        : const Color(0xFFFECACA),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      factor.isPositive
                          ? Icons.add_circle_outline
                          : Icons.remove_circle_outline,
                      color: factor.isPositive
                          ? AppColors.emeraldGreen
                          : AppColors.destructiveRed,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isArabic ? factor.titleAr : factor.titleEn,
                        style: TextStyle(
                          fontSize: 12,
                          color: factor.isPositive
                              ? const Color(0xFF166534)
                              : const Color(0xFF991B1B),
                        ),
                      ),
                    ),
                    Text(
                      '${factor.isPositive ? '+' : '-'}${factor.impactPercent.round()}%',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: factor.isPositive
                            ? AppColors.emeraldGreen
                            : AppColors.destructiveRed,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 14),

            // Strategic Tips
            Text(
              isArabic
                  ? 'توصيات الذكاء الاصطناعي لضمان أعلى تقدير:'
                  : 'AI Recommendations to Maximize Mastery:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 6),
            ...prediction.strategicTips.map((tip) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💡 ', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Text(
                        tip,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 14),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryRoyalBlue,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => Navigator.pop(context),
              child: Text(isArabic ? 'تم وفهمت التوصيات' : 'Got it'),
            ),
          ],
        ),
      ),
    );
  }
}
