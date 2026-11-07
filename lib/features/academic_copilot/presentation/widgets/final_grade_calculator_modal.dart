import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';

class FinalGradeCalculatorModal extends StatefulWidget {
  final String courseName;
  final String courseCode;

  const FinalGradeCalculatorModal({
    super.key,
    this.courseName = 'Database Systems (1)',
    this.courseCode = 'MIS303',
  });

  static void show(BuildContext context, {String courseName = 'Database Systems (1)', String courseCode = 'MIS303'}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FinalGradeCalculatorModal(courseName: courseName, courseCode: courseCode),
    );
  }

  @override
  State<FinalGradeCalculatorModal> createState() => _FinalGradeCalculatorModalState();
}

class _FinalGradeCalculatorModalState extends State<FinalGradeCalculatorModal> {
  double _midtermScore = 15; // out of 20
  double _quizzesScore = 16; // out of 20
  double _attendanceScore = 10; // out of 10
  String _targetGrade = 'A'; // A, B+, B, C+, Pass

  final Map<String, double> _targets = {
    'A+ (90%+)': 90,
    'A (85%+)': 85,
    'B+ (80%+)': 80,
    'B (75%+)': 75,
    'C+ (70%+)': 70,
    'C (65%+)': 65,
    'Pass (50%)': 50,
  };

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    final currentTotalYearWork = _midtermScore + _quizzesScore + _attendanceScore; // out of 50
    final targetPercent = _targets[_targetGrade] ?? 85;
    final finalExamTotal = 50.0; // EELU bylaw: 50% year work, 50% final exam
    final requiredInFinal = targetPercent - currentTotalYearWork;
    final isAchievable = requiredInFinal <= finalExamTotal;
    final isAlreadySecured = requiredInFinal <= 0;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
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
            // Handle bar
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

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.calculate_outlined, color: AppColors.primaryRoyalBlue, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'توقع درجة الفاينال والتقدير النهائي' : 'Final Grade & Target Predictor',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      Text(
                        '${widget.courseCode} • ${widget.courseName}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Interactive Sliders for Coursework
            _buildScoreSlider(
              label: isArabic ? 'درجة الميدترم (من 20)' : 'Midterm Exam (out of 20)',
              value: _midtermScore,
              max: 20,
              onChanged: (v) => setState(() => _midtermScore = v),
            ),
            _buildScoreSlider(
              label: isArabic ? 'الكويزات والتكليفات (من 20)' : 'Quizzes & Assignments (out of 20)',
              value: _quizzesScore,
              max: 20,
              onChanged: (v) => setState(() => _quizzesScore = v),
            ),
            _buildScoreSlider(
              label: isArabic ? 'أعمال السنة والحضور (من 10)' : 'Attendance & Participation (out of 10)',
              value: _attendanceScore,
              max: 10,
              onChanged: (v) => setState(() => _attendanceScore = v),
            ),

            const Divider(height: 24),

            // Target Grade Picker
            Text(
              isArabic ? 'التقدير المستهدف اللي نفسك تجيبه:' : 'Your Target Final Grade:',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _targets.keys.map((grade) {
                  final isSelected = _targetGrade == grade;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: ChoiceChip(
                      label: Text(grade, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      selected: isSelected,
                      selectedColor: AppColors.primaryRoyalBlue,
                      labelStyle: TextStyle(color: isSelected ? Colors.white : AppColors.textMain),
                      onSelected: (_) => setState(() => _targetGrade = grade),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Prediction Result Box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isAlreadySecured
                    ? const Color(0xFFF0FDF4)
                    : isAchievable
                        ? const Color(0xFFEFF6FF)
                        : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isAlreadySecured
                      ? const Color(0xFFBBF7D0)
                      : isAchievable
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
                          isArabic ? 'مجموعك في أعمال السنة حالياً:' : 'Current Coursework Score:',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${currentTotalYearWork.toStringAsFixed(1)} / 50',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  if (isAlreadySecured) ...[
                    const Icon(Icons.check_circle_outline, color: AppColors.emeraldGreen, size: 36),
                    const SizedBox(height: 6),
                    Text(
                      isArabic ? '🎉 مبروك! التقدير مضمون بمجرد حضور الفاينال' : '🎉 Secured! Target grade reached even with minimum pass in final',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF166534)),
                      textAlign: TextAlign.center,
                    ),
                  ] else if (isAchievable) ...[
                    Text(
                      isArabic ? 'الدرجة المطلوبة في امتحان الفاينال:' : 'Required in Final Exam:',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${requiredInFinal.toStringAsFixed(1)} / 50',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.primaryRoyalBlue),
                    ),
                    Text(
                      isArabic
                          ? 'أي ما يعادل ${(requiredInFinal / 50 * 100).toStringAsFixed(0)}% في ورقة الفاينال لتأكيد تقدير $_targetGrade'
                          : 'Equivalent to ${(requiredInFinal / 50 * 100).toStringAsFixed(0)}% in final paper to secure $_targetGrade',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF1E40AF)),
                    ),
                  ] else ...[
                    const Icon(Icons.warning_amber_rounded, color: AppColors.destructiveRed, size: 36),
                    const SizedBox(height: 6),
                    Text(
                      isArabic
                          ? 'تحتاج ${requiredInFinal.toStringAsFixed(1)} من 50 (أعلى من الدرجة النهائية). أقصى تقدير متاح حالياً هو ${(currentTotalYearWork + 50 >= 80) ? 'B+' : (currentTotalYearWork + 50 >= 75) ? 'B' : 'C+'}.'
                          : 'Target requires ${requiredInFinal.toStringAsFixed(1)}/50. Highest attainable grade is ${(currentTotalYearWork + 50 >= 80) ? 'B+' : 'B'}.',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.destructiveRed),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(isArabic ? 'إغلاق وحفظ الهدف' : 'Done & Save Target'),
              ),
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
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text('${value.toStringAsFixed(0)} / ${max.toInt()}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue)),
          ],
        ),
        Slider(
          value: value,
          min: 0,
          max: max,
          divisions: max.toInt(),
          activeColor: AppColors.primaryRoyalBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
