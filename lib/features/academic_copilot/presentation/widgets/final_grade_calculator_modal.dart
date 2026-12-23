import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/analytics_tools_helper.dart';
import '../../data/gemini_chat_service.dart';
import 'tool_source_badge.dart';

/// Pure calculation result for the Final Grade Estimator (exported for unit tests).
class FinalGradeScenario {
  final String label;
  final double targetTotal;
  final double requiredFinalScore;
  final bool isSecured;
  final bool isAchievable;

  const FinalGradeScenario({
    required this.label,
    required this.targetTotal,
    required this.requiredFinalScore,
    required this.isSecured,
    required this.isAchievable,
  });
}

class FinalGradeCalculation {
  final double courseworkTotal;
  final double courseworkMax;
  final double finalExamMax;
  final double requiredInFinal;
  final bool isAlreadySecured;
  final bool isAchievable;
  final String maxAttainableGrade;
  final List<FinalGradeScenario> scenarios;

  const FinalGradeCalculation({
    required this.courseworkTotal,
    required this.courseworkMax,
    required this.finalExamMax,
    required this.requiredInFinal,
    required this.isAlreadySecured,
    required this.isAchievable,
    required this.maxAttainableGrade,
    required this.scenarios,
  });

  static const List<MapEntry<String, double>> gradeThresholds = [
    MapEntry('A+ (90%+)', 90),
    MapEntry('A (85%+)', 85),
    MapEntry('B+ (80%+)', 80),
    MapEntry('B (75%+)', 75),
    MapEntry('C+ (70%+)', 70),
    MapEntry('C (65%+)', 65),
    MapEntry('Pass (50%)', 50),
  ];

  static FinalGradeCalculation compute({
    required double midtermScore,
    required double quizzesScore,
    required double attendanceScore,
    required double finalExamMax,
    required double targetPercent,
    double courseworkMax = 50.0,
  }) {
    final totalCoursework = midtermScore + quizzesScore + attendanceScore;
    final totalScale = courseworkMax + finalExamMax;
    final targetPoints = (targetPercent / 100.0) * totalScale;
    final required = targetPoints - totalCoursework;
    final maxPossiblePercent = ((totalCoursework + finalExamMax) / totalScale) * 100.0;

    String maxGrade = 'F (<50%)';
    for (final entry in gradeThresholds) {
      if (maxPossiblePercent >= entry.value) {
        maxGrade = entry.key;
        break;
      }
    }

    final scenarios = gradeThresholds.map((entry) {
      final needed = (entry.value / 100.0) * totalScale - totalCoursework;
      return FinalGradeScenario(
        label: entry.key,
        targetTotal: entry.value,
        requiredFinalScore: needed < 0 ? 0 : needed,
        isSecured: needed <= 0,
        isAchievable: needed <= finalExamMax,
      );
    }).toList();

    return FinalGradeCalculation(
      courseworkTotal: totalCoursework,
      courseworkMax: courseworkMax,
      finalExamMax: finalExamMax,
      requiredInFinal: required,
      isAlreadySecured: required <= 0,
      isAchievable: required <= finalExamMax,
      maxAttainableGrade: maxGrade,
      scenarios: scenarios,
    );
  }
}

class FinalGradeCalculatorModal extends StatefulWidget {
  final String courseName;
  final String courseCode;
  final AcademicProfileState? profileState;

  const FinalGradeCalculatorModal({
    super.key,
    this.courseName = 'Principles of Management',
    this.courseCode = 'MGT101',
    this.profileState,
  });

  static void show(
    BuildContext context, {
    String courseName = 'Principles of Management',
    String courseCode = 'MGT101',
    AcademicProfileState? profileState,
  }) {
    AcademicProfileState? resolved = profileState;
    if (resolved == null) {
      try {
        resolved = context.read<AcademicProfileCubit>().state;
      } catch (_) {}
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FinalGradeCalculatorModal(
        courseName: courseName,
        courseCode: courseCode,
        profileState: resolved,
      ),
    );
  }

  @override
  State<FinalGradeCalculatorModal> createState() =>
      _FinalGradeCalculatorModalState();
}

class _FinalGradeCalculatorModalState extends State<FinalGradeCalculatorModal> {
  late String _selectedCode;
  late String _selectedName;
  double _midtermScore = 15; // /20
  double _quizzesScore = 16; // /20
  double _attendanceScore = 9; // /10
  double _finalExamMax = 50; // 40, 50, or 60
  String _targetGrade = 'A (85%+)';

  bool _loadingAdvice = false;
  bool _isAiAdvice = false;
  String? _adviceText;

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.courseCode;
    _selectedName = widget.courseName;
  }

  Future<void> _fetchAdvice(
    FinalGradeCalculation calc,
    bool isArabic,
    String? examDateText,
  ) async {
    final profile = widget.profileState ?? const AcademicProfileState();
    setState(() => _loadingAdvice = true);
    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'final_calculator',
      profile: profile,
      input: {
        'courseCode': _selectedCode,
        'courseName': _selectedName,
        'courseworkTotal': calc.courseworkTotal,
        'finalExamMax': _finalExamMax,
        'targetGrade': _targetGrade,
        'requiredInFinal': calc.requiredInFinal,
        'isAchievable': calc.isAchievable,
        'examDate': examDateText,
      },
    );
    if (!mounted) return;
    if (res != null && res['advice'] is String && res['advice'].toString().trim().isNotEmpty) {
      setState(() {
        _loadingAdvice = false;
        _isAiAdvice = true;
        _adviceText = res['advice'].toString().trim();
      });
      return;
    }

    // Dynamic local fallback advice
    final pct = _finalExamMax > 0
        ? (calc.requiredInFinal / _finalExamMax * 100).clamp(0, 100)
        : 0;
    final local = isArabic
        ? (calc.isAlreadySecured
            ? 'أعمال السنة (${calc.courseworkTotal.toStringAsFixed(1)}/50) تضمن لك $_targetGrade؛ ركز في الفاينال على رفع التقدير للأعلى.'
            : calc.isAchievable
                ? 'تحتاج ${calc.requiredInFinal.toStringAsFixed(1)} من ${_finalExamMax.toInt()} (${pct.toStringAsFixed(0)}%) في $_selectedCode. ${examDateText != null ? 'امتحانك في $examDateText، ' : ''}قسّم المنهج وركّز على الأسئلة ذات الوزن الأعلى.'
                : 'الدرجة المطلوبة تتجاوز حد الفاينال. استهدف أعلى تقدير متاح (${calc.maxAttainableGrade}) لضمان أقصى معدل ممكن.')
        : (calc.isAlreadySecured
            ? 'Your coursework (${calc.courseworkTotal.toStringAsFixed(1)}/50) already secures $_targetGrade.'
            : calc.isAchievable
                ? 'You need ${calc.requiredInFinal.toStringAsFixed(1)}/${_finalExamMax.toInt()} (${pct.toStringAsFixed(0)}%) in $_selectedCode.'
                : 'Target exceeds final max; aim for ${calc.maxAttainableGrade}.');

    setState(() {
      _loadingAdvice = false;
      _isAiAdvice = false;
      _adviceText = local;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final profile = widget.profileState;
    final courses = profile != null
        ? AnalyticsToolsHelper.studentCourses(profile)
        : const [];

    final exam = AnalyticsToolsHelper.upcomingExamForCourse(_selectedCode);
    final examDateText = exam != null
        ? '${exam.date.day}/${exam.date.month}/${exam.date.year} (${exam.timeRange})'
        : null;

    final targetPercent = FinalGradeCalculation.gradeThresholds
            .where((e) => e.key == _targetGrade)
            .firstOrNull
            ?.value ??
        85.0;

    final calc = FinalGradeCalculation.compute(
      midtermScore: _midtermScore,
      quizzesScore: _quizzesScore,
      attendanceScore: _attendanceScore,
      finalExamMax: _finalExamMax,
      targetPercent: targetPercent,
    );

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
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.calculate_outlined,
                    color: AppColors.primaryRoyalBlue,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic
                            ? 'حاسبة تقديرية لدرجة الفاينال'
                            : 'Final Grade & Target Predictor',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '$_selectedCode • $_selectedName',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (courses.isNotEmpty) ...[
              if (!AnalyticsToolsHelper.hasRegisteredCourses(profile!))
                NoRegisteredCoursesNotice(isArabic: isArabic),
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
                    value: courses.any((c) => c.code == _selectedCode)
                        ? _selectedCode
                        : courses.first.code,
                    items: courses
                        .map<DropdownMenuItem<String>>(
                          (c) => DropdownMenuItem<String>(
                            value: c.code,
                            child: Text(
                              '${c.code} • ${c.localizedName(isArabic)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final match = courses.firstWhere((c) => c.code == v);
                      setState(() {
                        _selectedCode = match.code;
                        _selectedName = match.localizedName(isArabic);
                        _adviceText = null;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                examDateText != null
                    ? (isArabic
                        ? 'موعد امتحان المادة: $examDateText'
                        : 'Exam date: $examDateText')
                    : (isArabic
                        ? 'موعد امتحان المادة: غير منشور في الجدول الحالي'
                        : 'Exam date: Not published in current schedule'),
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 12),

            _buildScoreSlider(
              label: isArabic ? 'درجة الميدترم (من 20)' : 'Midterm (out of 20)',
              value: _midtermScore,
              max: 20,
              onChanged: (v) => setState(() {
                _midtermScore = v;
                _adviceText = null;
              }),
            ),
            _buildScoreSlider(
              label: isArabic
                  ? 'الكويزات والتكليفات (من 20)'
                  : 'Quizzes & Tasks (out of 20)',
              value: _quizzesScore,
              max: 20,
              onChanged: (v) => setState(() {
                _quizzesScore = v;
                _adviceText = null;
              }),
            ),
            _buildScoreSlider(
              label: isArabic
                  ? 'أعمال السنة والحضور (من 10)'
                  : 'Attendance & Participation (out of 10)',
              value: _attendanceScore,
              max: 10,
              onChanged: (v) => setState(() {
                _attendanceScore = v;
                _adviceText = null;
              }),
            ),

            // Final weight selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    isArabic ? 'الدرجة العظمى للفاينال:' : 'Final Exam Max:',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Wrap(
                  spacing: 6,
                  children: [40.0, 50.0, 60.0].map((w) {
                    final selected = _finalExamMax == w;
                    return ChoiceChip(
                      label: Text('${w.toInt()}', style: const TextStyle(fontSize: 11)),
                      selected: selected,
                      selectedColor: AppColors.primaryRoyalBlue,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppColors.textMain,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) => setState(() {
                        _finalExamMax = w;
                        _adviceText = null;
                      }),
                    );
                  }).toList(),
                ),
              ],
            ),

            const Divider(height: 20),
            Text(
              isArabic ? 'التقدير المستهدف:' : 'Target Final Grade:',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: FinalGradeCalculation.gradeThresholds.map((entry) {
                  final grade = entry.key;
                  final isSelected = _targetGrade == grade;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: ChoiceChip(
                      label: Text(
                        grade,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primaryRoyalBlue,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textMain,
                      ),
                      onSelected: (_) => setState(() {
                        _targetGrade = grade;
                        _adviceText = null;
                      }),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // Result Box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: calc.isAlreadySecured
                    ? const Color(0xFFF0FDF4)
                    : calc.isAchievable
                        ? const Color(0xFFEFF6FF)
                        : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: calc.isAlreadySecured
                      ? const Color(0xFFBBF7D0)
                      : calc.isAchievable
                          ? const Color(0xFFBFDBFE)
                          : const Color(0xFFFECACA),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isArabic ? 'مجموع أعمال السنة:' : 'Coursework Score:',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${calc.courseworkTotal.toStringAsFixed(1)} / 50',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 18),
                  if (calc.isAlreadySecured) ...[
                    const Icon(Icons.check_circle_outline, color: AppColors.emeraldGreen, size: 32),
                    const SizedBox(height: 6),
                    Text(
                      isArabic
                          ? 'التقدير ($_targetGrade) مضمون بأعمال السنة الحالية'
                          : 'Target $_targetGrade already secured with current coursework',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF166534),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ] else if (calc.isAchievable) ...[
                    Text(
                      isArabic ? 'الدرجة المطلوبة في الفاينال:' : 'Required in Final Exam:',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${calc.requiredInFinal.toStringAsFixed(1)} / ${_finalExamMax.toInt()}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryRoyalBlue,
                      ),
                    ),
                    Text(
                      isArabic
                          ? 'أي ${(calc.requiredInFinal / _finalExamMax * 100).toStringAsFixed(0)}% من ورقة الفاينال لتأكيد $_targetGrade'
                          : '${(calc.requiredInFinal / _finalExamMax * 100).toStringAsFixed(0)}% of final exam for $_targetGrade',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                  ] else ...[
                    const Icon(Icons.warning_amber_rounded, color: AppColors.destructiveRed, size: 32),
                    const SizedBox(height: 6),
                    Text(
                      isArabic
                          ? 'تحتاج ${calc.requiredInFinal.toStringAsFixed(1)} من ${_finalExamMax.toInt()} (أعلى من الدرجة النهائية). أقصى تقدير متاح حالياً هو ${calc.maxAttainableGrade}.'
                          : 'Requires ${calc.requiredInFinal.toStringAsFixed(1)}/${_finalExamMax.toInt()} (above max). Max attainable: ${calc.maxAttainableGrade}.',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.destructiveRed,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Scenarios summary
            Text(
              isArabic ? 'سيناريوهات كل التقديرات:' : 'All Grade Scenarios:',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: calc.scenarios.map((sc) {
                final text = sc.isSecured
                    ? '${sc.label}: ✓'
                    : sc.isAchievable
                        ? '${sc.label}: ${sc.requiredFinalScore.toStringAsFixed(1)}/${_finalExamMax.toInt()}'
                        : '${sc.label}: ✕';
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: sc.isAchievable
                        ? const Color(0xFFF1F5F9)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: sc.isAchievable
                          ? AppColors.textMain
                          : AppColors.destructiveRed,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            if (_adviceText != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ToolSourceBadge(
                      isAi: _isAiAdvice,
                      isArabic: isArabic,
                      isLoading: _loadingAdvice,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _adviceText!,
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loadingAdvice
                        ? null
                        : () => _fetchAdvice(calc, isArabic, examDateText),
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: Text(isArabic ? 'نصيحة للفاينال' : 'Exam Tip'),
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

  Widget _buildScoreSlider({
    required String label,
    required double value,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${value.toStringAsFixed(1)} / ${max.toInt()}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryRoyalBlue,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: 0,
          max: max,
          divisions: (max * 2).toInt(),
          activeColor: AppColors.primaryRoyalBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
