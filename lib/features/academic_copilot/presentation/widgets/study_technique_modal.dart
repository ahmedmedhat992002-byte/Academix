import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';

class StudyTechniqueModal extends StatefulWidget {
  final String courseName;

  const StudyTechniqueModal({
    super.key,
    this.courseName = 'Business Law & Regulations',
  });

  static void show(BuildContext context, {String courseName = 'Business Law & Regulations'}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StudyTechniqueModal(courseName: courseName),
    );
  }

  @override
  State<StudyTechniqueModal> createState() => _StudyTechniqueModalState();
}

class _StudyTechniqueModalState extends State<StudyTechniqueModal> {
  int _question1 = 0; // 0: Law/Theory, 1: Coding, 2: Math
  int _question2 = 0; // 0: > 2 weeks, 1: 3-5 days, 2: 24 hrs
  int _question3 = 0; // 0: Remembering definitions, 1: Syntax errors, 2: Calculations
  bool _showResult = false;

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
        child: _showResult ? _buildResult(isArabic) : _buildQuestions(isArabic),
      ),
    );
  }

  Widget _buildQuestions(bool isArabic) {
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

        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.psychology_outlined, color: AppColors.primaryRoyalBlue, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'محدد أسلوب المذاكرة العلمي الأنسب' : 'Study Technique Matcher AI',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  Text(
                    widget.courseName,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Q1
        Text(
          isArabic ? '1. إيه الطبيعة الغالبة على المادة دي؟' : '1. What is the core nature of this course?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        _buildRadioTile(0, 0, isArabic ? 'نظري، حفظ، نصوص وقوانين' : 'Law, Concepts, Theory', _question1, (v) => setState(() => _question1 = v)),
        _buildRadioTile(0, 1, isArabic ? 'عملي، كودينج، وبرمجة شاشات' : 'Coding, Labs, Implementation', _question1, (v) => setState(() => _question1 = v)),
        _buildRadioTile(0, 2, isArabic ? 'رياضيات، معادلات، ومسائل مالية' : 'Math, Calculations, Financials', _question1, (v) => setState(() => _question1 = v)),

        const SizedBox(height: 12),
        // Q2
        Text(
          isArabic ? '2. فاضل قد إيه على الامتحان؟' : '2. Time remaining before examination?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        _buildRadioTile(1, 0, isArabic ? 'أكثر من أسبوعين (براح وتأسيس)' : '> 2 Weeks (Foundation Time)', _question2, (v) => setState(() => _question2 = v)),
        _buildRadioTile(1, 1, isArabic ? 'من 3 إلى 5 أيام (مكثف)' : '3 to 5 Days (Intensive)', _question2, (v) => setState(() => _question2 = v)),
        _buildRadioTile(1, 2, isArabic ? 'أقل من 48 ساعة (طوارئ ليلة الامتحان)' : '< 48 Hours (Crunch Mode)', _question2, (v) => setState(() => _question2 = v)),

        const SizedBox(height: 12),
        // Q3
        Text(
          isArabic ? '3. أكتر حاجة بتضيع منك درجات؟' : '3. Where do you lose most marks?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        _buildRadioTile(2, 0, isArabic ? 'بنسى التعريفات والفرق بين المصطلحات' : 'Forgetting Terms & Classifications', _question3, (v) => setState(() => _question3 = v)),
        _buildRadioTile(2, 1, isArabic ? 'بفهم الفكرة بس لما أجي أكتب بيدي بلخبط' : 'Syntax Errors & Blank Screen Freeze', _question3, (v) => setState(() => _question3 = v)),
        _buildRadioTile(2, 2, isArabic ? 'خطوات الحل والترتيب في المسائل' : 'Calculation Steps & Formula Selection', _question3, (v) => setState(() => _question3 = v)),

        const SizedBox(height: 16),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: () => setState(() => _showResult = true),
            child: Text(isArabic ? 'تحديد الخطة وتقنية المذاكرة' : 'Diagnose Best Study Technique'),
          ),
        ),
      ],
    );
  }

  Widget _buildRadioTile(int qNum, int val, String text, int currentVal, ValueChanged<int> onSelect) {
    final isSelected = currentVal == val;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected ? AppColors.primaryRoyalBlue : AppColors.borderSubtle,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onSelect(val),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18,
                color: isSelected ? AppColors.primaryRoyalBlue : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.primaryRoyalBlue : AppColors.textMain,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResult(bool isArabic) {
    String methodTitle = '';
    String methodDesc = '';
    List<String> actionSteps = [];

    if (_question1 == 0) {
      // Theoretical / Law
      methodTitle = isArabic ? 'تقنية الاسترجاع النشط والخرائط (Active Recall + Spaced Repetition)' : 'Active Recall & Spaced Repetition';
      methodDesc = isArabic
          ? 'المواد القانونية والنظرية لا تُذاكر بالقراءة المتكررة! الأبحاث تثبت أن حل أسئلة وتلخيص الشريحة من الذاكرة يرفع التذكر بنسبة 80%.'
          : 'Theoretical law courses fail with passive re-reading. Active retrieval doubles retention.';
      actionSteps = isArabic
          ? [
              'اقرأ الجزئية مرة واحدة ثم أغلق الملخص واكتب 3 نقاط رئيسية من ذاكرتك.',
              'استخدم كويز الـ AI على التطبيق بعد كل فصل لاختبار الاستيعاب الفوري.',
              'حوّل القوانين والتعريفات لبطاقات فلاشية (Flashcards).',
            ]
          : [
              'Read once, close the book, and write 3 summary bullets from memory.',
              'Generate 10 MCQ quiz questions using APARS AI after each module.',
              'Create fast comparative tables for legal terms and rights.',
            ];
    } else if (_question1 == 1) {
      // Practical / Coding
      methodTitle = isArabic ? 'طريقة فاينمان والممارسة الموزعة (Feynman + Hands-on Lab)' : 'Feynman Technique & Hands-on Lab';
      methodDesc = isArabic
          ? 'البرمجة وقواعد البيانات لا تثبت إلا بالحل العملي. تخيل أنك تشرح الكود لشخص مبتدئ واكتب الكود بيدك بدون نسخ.'
          : 'Programming concepts require deliberate coding practice and explanation.';
      actionSteps = isArabic
          ? [
              'افتح الـ IDE واكتب الأكواد الأساسية بنفسك بدون Copy/Paste.',
              'اشرح منطق الـ Database Queries لزميل دراسة (Peer Match).',
              'حل الأخطاء البرمجية (Debugging) بنفسك لترسيخ المفاهيم.',
            ]
          : [
              'Write code from scratch in IDE without copy-pasting.',
              'Explain ERD relationships and queries to a peer student.',
              'Practice writing SQL on paper as exam simulation.',
            ];
    } else {
      // Math / Quantitative
      methodTitle = isArabic ? 'التدريب المتعاقب والحل العكسي (Problem Interleaving)' : 'Problem Interleaving & Formula Mapping';
      methodDesc = isArabic
          ? 'المواد الرياضية والمحاسبية تتطلب حل مسائل متنوعة ومختلطة لتدريب العقل على اختيار القانون المناسب.'
          : 'Quantitative courses require mixed problem sets rather than repetitive single formulas.';
      actionSteps = isArabic
          ? [
              'اكتب ورقة واحدة مجمعة (Formula Sheet) لكل القوانين الرياضية مع وحدات القياس.',
              'حل مسألة من كل فصل بالتبادل، وليس كل مسائل فصل واحد على حدة.',
              'راجع مسائل الميدترم والامتحانات السابقة لنفس الدكتور.',
            ]
          : [
              'Maintain a 1-page quick formula map for quick reference.',
              'Interleave problems from different chapters to build intuition.',
              'Practice under timed conditions simulating real exam room.',
            ];
    }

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
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.stars, color: AppColors.emeraldGreen, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      methodTitle,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF166534)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                methodDesc,
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF166534), height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Text(
          isArabic ? 'خطة التنفيذ المقترحة لك:' : 'Actionable Study Protocol:',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
        const SizedBox(height: 8),
        ...actionSteps.map((step) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle_outline, size: 16, color: AppColors.accentTeal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(step, style: const TextStyle(fontSize: 11.5, color: AppColors.textMain, height: 1.35)),
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 16),
        SizedBox(
          height: 44,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isArabic ? 'تطبيق هذا الأسلوب الآن' : 'Apply Study Protocol'),
          ),
        ),
      ],
    );
  }
}
