import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/academic_copilot_data.dart';

class LectureQuizAiModal extends StatefulWidget {
  final String courseCode;
  final String courseName;

  const LectureQuizAiModal({
    super.key,
    this.courseCode = 'MIS303',
    this.courseName = 'Database Systems (1)',
  });

  static void show(BuildContext context, {String courseCode = 'MIS303', String courseName = 'Database Systems (1)'}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LectureQuizAiModal(courseCode: courseCode, courseName: courseName),
    );
  }

  @override
  State<LectureQuizAiModal> createState() => _LectureQuizAiModalState();
}

class _LectureQuizAiModalState extends State<LectureQuizAiModal> {
  int _currentQuestionIndex = 0;
  int? _selectedOptionIndex;
  bool _isSubmitted = false;
  int _score = 0;
  bool _isFinished = false;

  late List<QuizQuestion> _questions;

  @override
  void initState() {
    super.initState();
    final quizzes = AcademicCopilotRepository.courseQuizzes;
    _questions = quizzes[widget.courseCode] ??
        quizzes['MIS303'] ??
        quizzes.values.firstOrNull ??
        const [];
  }

  void _submitAnswer() {
    if (_selectedOptionIndex == null) return;
    setState(() {
      _isSubmitted = true;
      if (_selectedOptionIndex == _questions[_currentQuestionIndex].correctIndex) {
        _score++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedOptionIndex = null;
        _isSubmitted = false;
      });
    } else {
      setState(() {
        _isFinished = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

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
        child: _isFinished ? _buildResultView(isArabic) : _buildQuizView(isArabic),
      ),
    );
  }

  Widget _buildQuizView(bool isArabic) {
    final q = _questions[_currentQuestionIndex];
    final options = q.getOptions(isArabic);

    return Column(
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

        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.quiz_outlined, color: AppColors.primaryRoyalBlue, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isArabic ? 'كويز المحاضرة التفاعلي (AI)' : 'Lecture-to-Quiz AI',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_currentQuestionIndex + 1} / ${_questions.length}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${widget.courseCode} • ${widget.courseName} (Lecture 4 Slide Deck)',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),

        // Question Box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.scaffoldBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Text(
            q.getQuestion(isArabic),
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.textMain, height: 1.4),
          ),
        ),
        const SizedBox(height: 14),

        // Options List
        ...List.generate(options.length, (idx) {
          final isSelected = _selectedOptionIndex == idx;
          final isCorrect = idx == q.correctIndex;

          Color borderColor = AppColors.borderSubtle;
          Color bgColor = Colors.white;

          if (_isSubmitted) {
            if (isCorrect) {
              borderColor = AppColors.emeraldGreen;
              bgColor = const Color(0xFFF0FDF4);
            } else if (isSelected) {
              borderColor = AppColors.destructiveRed;
              bgColor = const Color(0xFFFEF2F2);
            }
          } else if (isSelected) {
            borderColor = AppColors.primaryRoyalBlue;
            bgColor = const Color(0xFFEFF6FF);
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: _isSubmitted ? null : () => setState(() => _selectedOptionIndex = idx),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor, width: isSelected || (_isSubmitted && isCorrect) ? 1.5 : 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isSubmitted && isCorrect
                            ? AppColors.emeraldGreen
                            : _isSubmitted && isSelected
                                ? AppColors.destructiveRed
                                : isSelected
                                    ? AppColors.primaryRoyalBlue
                                    : AppColors.surfaceSecondary,
                      ),
                      child: Center(
                        child: Text(
                          String.fromCharCode(65 + idx),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected || (_isSubmitted && isCorrect) ? Colors.white : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        options[idx],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: _isSubmitted && isCorrect
                              ? const Color(0xFF166534)
                              : _isSubmitted && isSelected
                                  ? AppColors.destructiveRed
                                  : AppColors.textMain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        if (_isSubmitted) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, size: 16, color: Color(0xFF166534)),
                    const SizedBox(width: 6),
                    Text(
                      isArabic ? 'تفسير الإجابة النموذجية من المحاضرة:' : 'AI Lecture Concept Explanation:',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF166534)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  q.getExplanation(isArabic),
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF166534), height: 1.35),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: _selectedOptionIndex == null
                ? null
                : _isSubmitted
                    ? _nextQuestion
                    : _submitAnswer,
            child: Text(
              _isSubmitted
                  ? (_currentQuestionIndex < _questions.length - 1
                      ? (isArabic ? 'السؤال التالي' : 'Next Question')
                      : (isArabic ? 'عرض النتيجة النهائية' : 'View Results'))
                  : (isArabic ? 'تأكيد الإجابة' : 'Submit Answer'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultView(bool isArabic) {
    final percent = (_score / _questions.length * 100).toInt();
    final isPassed = percent >= 60;

    return Column(
      mainAxisSize: MainAxisSize.min,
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
        const SizedBox(height: 20),
        Icon(
          isPassed ? Icons.emoji_events_outlined : Icons.sentiment_dissatisfied,
          color: isPassed ? AppColors.accentTeal : AppColors.warningAmber,
          size: 54,
        ),
        const SizedBox(height: 12),
        Text(
          isArabic ? 'اكتمل اختبار المحاضرة بنجاح!' : 'Lecture Quiz Completed!',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        const SizedBox(height: 4),
        Text(
          '$_score / ${_questions.length} ($percent%)',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
        ),
        const SizedBox(height: 10),
        Text(
          isPassed
              ? (isArabic
                  ? 'أداء ممتاز! استيعابك لمفاهيم المحاضرة عالي جداً وجاهز للميدترم والفاينال.'
                  : 'Great job! Strong mastery of core concepts from this lecture.')
              : (isArabic
                  ? 'تحتاج لمراجعة جزئيات المحاضرة مرة أخرى أو الاطلاع على الكبسولات التعليمية السريعة.'
                  : 'Review the lecture slides and micro-topics to reinforce knowledge gaps.'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isArabic ? 'تم وحفظ النتيجة' : 'Done & Save'),
          ),
        ),
      ],
    );
  }
}
