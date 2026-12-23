import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/analytics_tools_helper.dart';
import '../../data/gemini_chat_service.dart';
import 'tool_source_badge.dart';

class StudyStyleDiagnosis {
  final String methodTitle;
  final String methodDesc;
  final List<String> actionSteps;

  const StudyStyleDiagnosis({
    required this.methodTitle,
    required this.methodDesc,
    required this.actionSteps,
  });

  /// Computes a local study diagnosis that varies with ALL 3 answers,
  /// course name, exam proximity, and term load.
  static StudyStyleDiagnosis diagnoseLocal({
    required bool isArabic,
    required String courseName,
    required int nature, // 0 theory, 1 coding, 2 math
    required int timeLeft, // 0 >2w, 1 3-5d, 2 <48h
    required int challenge, // 0 terms, 1 coding/syntax, 2 formulas, 3 focus
    required int termLoadCount,
    int? daysUntilExam,
  }) {
    final urgencyNoteAr = daysUntilExam != null
        ? 'موعد امتحان $courseName بعد $daysUntilExam يوم'
        : (timeLeft == 2
            ? 'وضع طوارئ (أقل من 48 ساعة)'
            : timeLeft == 1
                ? 'مراجعة مكثفة (3-5 أيام)'
                : 'تأسيس مريح (أكثر من أسبوعين)');
    final urgencyNoteEn = daysUntilExam != null
        ? '$courseName exam in $daysUntilExam days'
        : (timeLeft == 2
            ? 'Crunch mode (<48h)'
            : timeLeft == 1
                ? 'Intensive review (3-5 days)'
                : 'Foundation phase (>2 weeks)');

    final title = switch ((nature, timeLeft)) {
      (0, 2) => isArabic
          ? 'المسح السريع + خرائط الاسترجاع ($courseName)'
          : 'Rapid Triage + Active Recall ($courseName)',
      (0, 1) => isArabic
          ? 'الاسترجاع النشط الموقوت ($courseName)'
          : 'Timed Active Recall ($courseName)',
      (0, _) => isArabic
          ? 'التكرار المتباعد والخرائط الذهنية ($courseName)'
          : 'Spaced Repetition & Concept Maps ($courseName)',
      (1, 2) => isArabic
          ? 'تطبيق الأنماط المتكررة وتصحيح الأخطاء ($courseName)'
          : 'Core Pattern Drills & Debugging ($courseName)',
      (1, _) => isArabic
          ? 'طريقة فاينمان + التطبيق العملي المتدرج ($courseName)'
          : 'Feynman + Incremental Lab Practice ($courseName)',
      (2, 2) => isArabic
          ? 'ورقة القوانين + مسائل الامتحانات السابقة ($courseName)'
          : 'Formula Sheet + Past Paper Drills ($courseName)',
      (_, _) => isArabic
          ? 'التدريب المتعاقب وحل المسائل المتنوعة ($courseName)'
          : 'Problem Interleaving & Step-by-Step Drills ($courseName)',
    };

    final challengeTip = switch (challenge) {
      0 => isArabic
          ? 'لمشكلة نسيان المصطلحات: اختبر نفسك ببطاقات تعريفية قصيرة بعد كل فقرة دون النظر للملخص.'
          : 'For term retention: self-test with brief flashcards after every section.',
      1 => isArabic
          ? 'لمشكلة التطبيق والكتابة: أغلق الحل النموذجي واكتب الخطوات أو الكود كاملاً بيدك ثم قارن.'
          : 'For blank-page freeze: write solutions from scratch before checking the reference.',
      2 => isArabic
          ? 'لمشكلة خطوات الحل: قسّم كل مسألة إلى 3 خطوات ثابتة (المعطيات ← القانون ← التحقق من الوحدة).'
          : 'For calculation steps: standardize every problem into Givens -> Formula -> Check.',
      _ => isArabic
          ? 'لمشكلة تشتت التركيز: اعتمد جلسات 25 دقيقة تركيز تام + 5 دقائق راحة مع إبعاد الهاتف.'
          : 'For focus drift: use strict 25/5 Pomodoro blocks with notifications silenced.',
    };

    final loadTip = termLoadCount >= 5
        ? (isArabic
            ? 'بما أن لديك $termLoadCount مقررات هذا الفصل، خصص حصصاً قصيرة يومية بدلاً من جلسة طويلة متعبة.'
            : 'With $termLoadCount courses this term, use shorter daily blocks to prevent burnout.')
        : (isArabic
            ? 'وزّع وقتك بين الفهم العميق وحل اختبار من 10 أسئلة لقياس التقدم.'
            : 'Balance deep review with a 10-question self-quiz to verify mastery.');

    final desc = isArabic
        ? 'تشخيص مخصص لمقرر $courseName ($urgencyNoteAr).'
        : 'Tailored diagnosis for $courseName ($urgencyNoteEn).';

    final steps = <String>[
      challengeTip,
      if (timeLeft == 2)
        (isArabic
            ? 'ركّز على أعلى 20% من الموضوعات تكراراً في الامتحانات السابقة ولا تفتح أبواباً جديدة متأخراً.'
            : 'Prioritize the top 20% most-tested topics and past exam questions.')
      else if (timeLeft == 1)
        (isArabic
            ? 'قسّم المنهج على الأيام المتبقية مع تخصيص اليوم الأخير لمحاكاة امتحان كاملة.'
            : 'Split syllabus across remaining days, reserving the final day for a mock exam.')
      else
        (isArabic
            ? 'راجع كل محاضرة خلال 24 ساعة من شرحها وحل 5 أسئلة تطبيقية أسبوعياً.'
            : 'Review each lecture within 24 hours and solve 5 practice items weekly.'),
      loadTip,
    ];

    return StudyStyleDiagnosis(
      methodTitle: title,
      methodDesc: desc,
      actionSteps: steps,
    );
  }
}

class StudyTechniqueModal extends StatefulWidget {
  final String courseName;
  final AcademicProfileState? profileState;

  const StudyTechniqueModal({
    super.key,
    this.courseName = 'Principles of Management',
    this.profileState,
  });

  static void show(
    BuildContext context, {
    String courseName = 'Principles of Management',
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
      builder: (_) => StudyTechniqueModal(
        courseName: courseName,
        profileState: resolved,
      ),
    );
  }

  @override
  State<StudyTechniqueModal> createState() => _StudyTechniqueModalState();
}

class _StudyTechniqueModalState extends State<StudyTechniqueModal> {
  String _selectedCode = '';
  late String _selectedName;
  int _question1 = 0; // 0: Theory, 1: Coding, 2: Math
  int _question2 = 0; // 0: > 2 weeks, 1: 3-5 days, 2: < 48 hrs
  int _question3 = 0; // 0: Terms, 1: Practice, 2: Formulas, 3: Focus
  bool _showResult = false;

  bool _loadingAi = false;
  bool _isAiResult = false;
  StudyStyleDiagnosis? _aiDiagnosis;

  @override
  void initState() {
    super.initState();
    _selectedName = widget.courseName;
    final profile = widget.profileState;
    if (profile != null) {
      final courses = AnalyticsToolsHelper.studentCourses(profile);
      if (courses.isNotEmpty) {
        _selectedCode = courses.first.code;
        _syncExamTime();
      }
    }
  }

  void _syncExamTime() {
    if (_selectedCode.isEmpty) return;
    final exam = AnalyticsToolsHelper.upcomingExamForCourse(_selectedCode);
    final days = AnalyticsToolsHelper.daysUntilExam(exam);
    if (days != null) {
      if (days <= 2) {
        _question2 = 2;
      } else if (days <= 7) {
        _question2 = 1;
      } else {
        _question2 = 0;
      }
    }
  }

  Future<void> _diagnose() async {
    setState(() {
      _showResult = true;
      _loadingAi = true;
    });
    final profile = widget.profileState ?? const AcademicProfileState();
    final exam = _selectedCode.isNotEmpty
        ? AnalyticsToolsHelper.upcomingExamForCourse(_selectedCode)
        : null;
    final days = AnalyticsToolsHelper.daysUntilExam(exam);

    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'study_style',
      profile: profile,
      input: {
        'courseCode': _selectedCode,
        'courseName': _selectedName,
        'natureIndex': _question1,
        'timeIndex': _question2,
        'challengeIndex': _question3,
        'daysUntilExam': days,
      },
    );
    if (!mounted) return;
    if (res != null && res['methodTitle'] is String) {
      final stepsRaw = res['steps'];
      final steps = stepsRaw is List
          ? stepsRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : <String>[];
      if (steps.isNotEmpty) {
        setState(() {
          _loadingAi = false;
          _isAiResult = true;
          _aiDiagnosis = StudyStyleDiagnosis(
            methodTitle: res['methodTitle'].toString(),
            methodDesc: res['methodDesc']?.toString() ?? '',
            actionSteps: steps,
          );
        });
        return;
      }
    }
    setState(() {
      _loadingAi = false;
      _isAiResult = false;
      _aiDiagnosis = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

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
        child: _showResult
            ? _buildResult(isArabic)
            : _buildQuestions(isArabic),
      ),
    );
  }

  Widget _buildQuestions(bool isArabic) {
    final profile = widget.profileState;
    final courses = profile != null
        ? AnalyticsToolsHelper.studentCourses(profile)
        : const [];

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
              child: const Icon(
                Icons.psychology_outlined,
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
                    isArabic ? 'أسلوب المذاكرة' : 'Study Style Matcher',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  Text(
                    _selectedName,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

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
                    _syncExamTime();
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        Text(
          isArabic
              ? '1. ما الطبيعة الغالبة على المادة؟'
              : '1. What is the core nature of this course?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        _buildRadioTile(
          0,
          isArabic ? 'نظري، مفاهيم، وقوانين' : 'Concepts, Theory & Law',
          _question1,
          (v) => setState(() => _question1 = v),
        ),
        _buildRadioTile(
          1,
          isArabic ? 'عملي، برمجة، وتطبيقات' : 'Coding, Labs & Systems',
          _question1,
          (v) => setState(() => _question1 = v),
        ),
        _buildRadioTile(
          2,
          isArabic ? 'رياضيات، محاسبة، ومسائل' : 'Math, Accounting & Formulas',
          _question1,
          (v) => setState(() => _question1 = v),
        ),

        const SizedBox(height: 10),
        Text(
          isArabic
              ? '2. كم يتبقى على الامتحان؟'
              : '2. Time remaining before exam?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        _buildRadioTile(
          0,
          isArabic ? 'أكثر من أسبوعين' : '> 2 Weeks',
          _question2,
          (v) => setState(() => _question2 = v),
        ),
        _buildRadioTile(
          1,
          isArabic ? 'من 3 إلى 7 أيام' : '3 to 7 Days',
          _question2,
          (v) => setState(() => _question2 = v),
        ),
        _buildRadioTile(
          2,
          isArabic ? 'أقل من 48 ساعة (طوارئ)' : '< 48 Hours (Crunch)',
          _question2,
          (v) => setState(() => _question2 = v),
        ),

        const SizedBox(height: 10),
        Text(
          isArabic
              ? '3. ما أكبر تحدٍ يواجهك في هذه المادة؟'
              : '3. Where do you lose most marks?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        _buildRadioTile(
          0,
          isArabic ? 'نسيان التعريفات والمصطلحات' : 'Forgetting Terms',
          _question3,
          (v) => setState(() => _question3 = v),
        ),
        _buildRadioTile(
          1,
          isArabic ? 'صعوبة التطبيق والكتابة من الصفر' : 'Blank-Page / Syntax Freeze',
          _question3,
          (v) => setState(() => _question3 = v),
        ),
        _buildRadioTile(
          2,
          isArabic ? 'خطوات الحل واختيار القانون' : 'Formula & Step Ordering',
          _question3,
          (v) => setState(() => _question3 = v),
        ),
        _buildRadioTile(
          3,
          isArabic ? 'تشتت التركيز وطول المنهج' : 'Focus Drift & Volume',
          _question3,
          (v) => setState(() => _question3 = v),
        ),

        const SizedBox(height: 14),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: _diagnose,
            child: Text(
              isArabic ? 'تشخيص أسلوب المذاكرة' : 'Diagnose Study Style',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRadioTile(
    int val,
    String text,
    int currentVal,
    ValueChanged<int> onSelect,
  ) {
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 18,
                color: isSelected
                    ? AppColors.primaryRoyalBlue
                    : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.primaryRoyalBlue
                        : AppColors.textMain,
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
    final profile = widget.profileState ?? const AcademicProfileState();
    final exam = _selectedCode.isNotEmpty
        ? AnalyticsToolsHelper.upcomingExamForCourse(_selectedCode)
        : null;
    final days = AnalyticsToolsHelper.daysUntilExam(exam);

    final local = StudyStyleDiagnosis.diagnoseLocal(
      isArabic: isArabic,
      courseName: _selectedName,
      nature: _question1,
      timeLeft: _question2,
      challenge: _question3,
      termLoadCount: profile.approvedTermCourseCodes.length,
      daysUntilExam: days,
    );
    final result = _aiDiagnosis ?? local;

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
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isArabic ? 'التشخيص وخطة المذاكرة' : 'Study Plan Diagnosis',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            ToolSourceBadge(
              isAi: _isAiResult,
              isArabic: isArabic,
              isLoading: _loadingAi,
            ),
          ],
        ),
        const SizedBox(height: 12),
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
              Text(
                result.methodTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF166534),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                result.methodDesc,
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...result.actionSteps.map(
          (step) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              '• $step',
              style: const TextStyle(fontSize: 12, height: 1.35),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _showResult = false),
                child: Text(isArabic ? 'تعديل الإجابات' : 'Edit Answers'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _loadingAi ? null : _diagnose,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(isArabic ? 'إعادة التشخيص' : 'Re-diagnose'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(isArabic ? 'إغلاق' : 'Close'),
        ),
      ],
    );
  }
}
