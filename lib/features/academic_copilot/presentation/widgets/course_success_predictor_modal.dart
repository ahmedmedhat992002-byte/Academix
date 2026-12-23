import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/analytics_tools_helper.dart';
import '../../data/course_success_predictor_service.dart';
import '../../data/gemini_chat_service.dart';
import 'tool_source_badge.dart';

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
  String _targetGrade = 'A';
  bool _hasCourseworkInput = false;
  double _courseworkScore = 36;
  int _weeklyHours = 6;

  bool _loadingAi = false;
  bool _isAiResult = false;
  String? _aiSummary;
  List<String>? _aiTips;

  static const _targets = ['A+', 'A', 'B+', 'B', 'C+', 'C'];

  @override
  void initState() {
    super.initState();
    final courses = AnalyticsToolsHelper.studentCourses(widget.profileState);
    if (widget.initialCourseCode != null &&
        widget.initialCourseCode!.isNotEmpty) {
      _selectedCourse = widget.initialCourseCode!;
    } else if (courses.isNotEmpty) {
      _selectedCourse = courses.first.code;
    } else {
      _selectedCourse = 'MGT101';
    }
    _runAiAnalysis();
  }

  Future<void> _runAiAnalysis() async {
    setState(() => _loadingAi = true);
    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'success_indicator',
      profile: widget.profileState,
      input: {
        'courseCode': _selectedCourse,
        'targetGrade': _targetGrade,
        'courseworkOutOf50': _hasCourseworkInput ? _courseworkScore : null,
        'weeklyStudyHours': _weeklyHours,
      },
    );
    if (!mounted) return;
    if (res != null && res['summary'] is String) {
      final tipsRaw = res['tips'];
      final tips = tipsRaw is List
          ? tipsRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : null;
      setState(() {
        _loadingAi = false;
        _isAiResult = true;
        _aiSummary = res['summary'].toString();
        _aiTips = (tips != null && tips.isNotEmpty) ? tips : null;
      });
    } else {
      setState(() {
        _loadingAi = false;
        _isAiResult = false;
        _aiSummary = null;
        _aiTips = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final courses = AnalyticsToolsHelper.studentCourses(widget.profileState);
    if (!courses.any((c) => c.code == _selectedCourse) && courses.isNotEmpty) {
      _selectedCourse = courses.first.code;
    }

    final prediction = CourseSuccessPredictorService.instance.predict(
      courseCode: _selectedCourse,
      profile: widget.profileState,
      isArabic: isArabic,
      targetGrade: _targetGrade,
      courseworkScoreOutOf50: _hasCourseworkInput ? _courseworkScore : null,
      weeklyStudyHours: _weeklyHours,
    );

    final score = prediction.probabilityPercent;
    final scoreColor = score >= 80
        ? AppColors.emeraldGreen
        : score >= 65
            ? AppColors.primaryRoyalBlue
            : AppColors.warningAmber;

    final displayedTips = _aiTips ?? prediction.strategicTips;
    final displayedSummary =
        _aiSummary ?? (isArabic ? prediction.summaryAr : prediction.summaryEn);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusModal),
        ),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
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
                            ? 'مؤشر نجاح استشاري تقديري'
                            : 'Advisory Success Estimate',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMain,
                        ),
                      ),
                      Text(
                        isArabic
                            ? 'تقدير استرشادي من بياناتك الفعلية ومدخلاتك'
                            : 'Advisory estimate from your real data & inputs',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                ToolSourceBadge(
                  isAi: _isAiResult,
                  isArabic: isArabic,
                  isLoading: _loadingAi,
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (!AnalyticsToolsHelper.hasRegisteredCourses(widget.profileState))
              NoRegisteredCoursesNotice(isArabic: isArabic),

            // Course selector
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
                  value: _selectedCourse,
                  items: courses.map((c) {
                    return DropdownMenuItem(
                      value: c.code,
                      child: Text(
                        '${c.code} • ${c.localizedName(isArabic)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _selectedCourse = v);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Target grade chips
            Text(
              isArabic ? 'التقدير المستهدف:' : 'Target Grade:',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: _targets.map((g) {
                final selected = _targetGrade == g;
                return ChoiceChip(
                  label: Text(g, style: const TextStyle(fontSize: 11)),
                  selected: selected,
                  selectedColor: AppColors.primaryRoyalBlue,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textMain,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) => setState(() => _targetGrade = g),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            // Optional coursework score toggle & slider
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                isArabic
                    ? 'إدخال درجة أعمال السنة الحالية (من 50)'
                    : 'Include current coursework score (out of 50)',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              value: _hasCourseworkInput,
              onChanged: (v) => setState(() => _hasCourseworkInput = v),
            ),
            if (_hasCourseworkInput)
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _courseworkScore,
                      min: 0,
                      max: 50,
                      divisions: 50,
                      activeColor: AppColors.primaryRoyalBlue,
                      onChanged: (v) => setState(() => _courseworkScore = v),
                    ),
                  ),
                  Text(
                    '${_courseworkScore.toStringAsFixed(0)} / 50',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

            // Weekly study hours
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isArabic ? 'ساعات المذاكرة الأسبوعية:' : 'Weekly study hours:',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(
                  isArabic ? '$_weeklyHours ساعة' : '$_weeklyHours hrs',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryRoyalBlue,
                  ),
                ),
              ],
            ),
            Slider(
              value: _weeklyHours.toDouble(),
              min: 1,
              max: 20,
              divisions: 19,
              activeColor: AppColors.accentTeal,
              onChanged: (v) => setState(() => _weeklyHours = v.round()),
            ),

            // Score Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [scoreColor.withValues(alpha: 0.1), Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scoreColor.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Text(
                    '$score%',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: scoreColor,
                    ),
                  ),
                  Text(
                    isArabic
                        ? 'فرصة تحقيق التقدير المستهدف ($targetGradeLabel$_targetGrade)'
                        : 'Estimated chance toward $_targetGrade',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: scoreColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _pill(
                        isArabic
                            ? 'المتوقع: ${prediction.predictedGrade}'
                            : 'Projected: ${prediction.predictedGrade}',
                        AppColors.primaryRoyalBlue,
                      ),
                      const SizedBox(width: 8),
                      _pill(
                        isArabic
                            ? 'دقة البيانات: ${prediction.confidenceLevel}'
                            : 'Confidence: ${prediction.confidenceLevel}',
                        AppColors.textMuted,
                      ),
                    ],
                  ),
                  if (displayedSummary != null &&
                      displayedSummary.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      displayedSummary,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMain,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            Text(
              isArabic ? 'العوامل المؤثرة من ملفك:' : 'Factors from your record:',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            ...prediction.factors.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      f.isPositive
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      size: 16,
                      color: f.isPositive
                          ? AppColors.emeraldGreen
                          : AppColors.destructiveRed,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isArabic ? f.titleAr : f.titleEn,
                        style: const TextStyle(fontSize: 11.5, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            Text(
              isArabic ? 'توصيات مخصصة:' : 'Tailored Recommendations:',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            ...displayedTips.map(
              (tip) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '• $tip',
                  style: const TextStyle(fontSize: 11.5, height: 1.35),
                ),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loadingAi ? null : _runAiAnalysis,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isArabic ? 'إعادة التحليل' : 'Re-analyze'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(isArabic ? 'إغلاق' : 'Close'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get targetGradeLabel => '';

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
