import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/academic_copilot_data.dart';
import '../../data/analytics_tools_helper.dart';
import '../../data/gemini_chat_service.dart';
import 'tool_source_badge.dart';

/// Generates 10 varied MCQs locally when Gemini is unavailable, using the
/// course, topic input, difficulty, and runSeed so each topic/run differs.
class LocalQuizGenerator {
  LocalQuizGenerator._();

  static List<QuizQuestion> generate({
    required String courseCode,
    required String courseName,
    required String topic,
    required String difficulty,
    required int runSeed,
  }) {
    final cleanTopic = topic.trim().isEmpty ? courseName : topic.trim();
    final rng = Random(
      courseCode.hashCode ^ cleanTopic.hashCode ^ difficulty.hashCode ^ (runSeed * 7919),
    );

    final pool = <QuizQuestion>[
      ...(AcademicCopilotRepository.courseQuizzes[courseCode] ?? const []),
    ];

    // Add topic-tailored analytical & conceptual MCQs so changing topic or
    // regenerating always produces fresh, topic-specific questions.
    final templates = <QuizQuestion>[
      QuizQuestion(
        questionEn: 'In $courseCode ($cleanTopic), what is the primary objective of applying core principles at the $difficulty level?',
        questionAr: 'في مقرر $courseCode حول موضوع "$cleanTopic"، ما الهدف الأساسي من تطبيق المبادئ الأساسية ($difficulty)؟',
        optionsEn: const [
          'Aligning decisions with measurable outcomes and structured analysis',
          'Skipping validation steps to save time',
          'Ignoring course prerequisites and constraints',
          'Relying solely on unverified assumptions',
        ],
        optionsAr: const [
          'ربط القرارات بنتائج قابلة للقياس وتحليل منظم',
          'تخطي خطوات التحقق لتوفير الوقت',
          'تجاهل المتطلبات والقيود التنظيمية',
          'الاعتماد فقط على افتراضات غير موثقة',
        ],
        correctIndex: 0,
        explanationEn: 'Structured analysis ensures measurable, defensible outcomes in $cleanTopic.',
        explanationAr: 'التحليل المنظم يضمن نتائج قابلة للقياس ومبنية على أسس سليمة في $cleanTopic.',
      ),
      QuizQuestion(
        questionEn: 'Which mistake most commonly reduces accuracy when solving $cleanTopic problems in $courseCode?',
        questionAr: 'أي خطأ يؤدي غالباً لضعف الدقة عند حل تطبيقات "$cleanTopic" في $courseCode؟',
        optionsEn: const [
          'Overlooking boundary conditions and problem assumptions',
          'Verifying intermediate steps before finalizing',
          'Comparing results against known benchmarks',
          'Documenting each step clearly',
        ],
        optionsAr: const [
          'إغفال الشروط الحدية وافتراضات المسألة',
          'مراجعة الخطوات الوسيطة قبل الاعتماد',
          'مقارنة النتائج بالمعايير المرجعية',
          'توثيق كل خطوة بوضوح',
        ],
        correctIndex: 0,
        explanationEn: 'Missing boundary conditions or assumptions invalidates the final conclusion.',
        explanationAr: 'إغفال الشروط والافتراضات يؤدي مباشرة لاستنتاجات غير دقيقة.',
      ),
      QuizQuestion(
        questionEn: 'When reviewing "$cleanTopic" for an exam in $courseCode, which practice builds strongest retention?',
        questionAr: 'عند مراجعة "$cleanTopic" لامتحان $courseCode، أي ممارسة تحقق أعلى تثبيت للمعلومة؟',
        optionsEn: [
          'Active recall with timed practice questions on $courseCode',
          'Passive re-reading of slides without self-testing',
          'Memorizing headings without understanding relationships',
          'Studying only the night before without examples',
        ],
        optionsAr: [
          'الاسترجاع النشط وحل أسئلة تطبيقية موقوتة على $courseCode',
          'إعادة قراءة الشرائح سلبياً دون اختبار ذاتي',
          'حفظ العناوين دون فهم العلاقات بين المفاهيم',
          'المذاكرة ليلة الامتحان فقط دون أمثلة',
        ],
        correctIndex: 0,
        explanationEn: 'Active recall paired with applied examples strengthens long-term exam readiness.',
        explanationAr: 'الاسترجاع النشط مع الأمثلة التطبيقية يرفع الجاهزية للامتحان بشكل ملحوظ.',
      ),
      QuizQuestion(
        questionEn: 'How does "$cleanTopic" connect to practical decision-making in $courseName?',
        questionAr: 'كيف يرتبط موضوع "$cleanTopic" باتخاذ القرار العملي في $courseName؟',
        optionsEn: const [
          'It provides structured criteria to evaluate alternatives',
          'It replaces all quantitative and qualitative evidence',
          'It applies only to theoretical definitions with no use case',
          'It eliminates the need for performance monitoring',
        ],
        optionsAr: const [
          'يوفر معايير منظمة لتقييم البدائل المتاحة',
          'يلغي الحاجة لأي بيانات كمية أو نوعية',
          'يقتصر على التعريفات النظرية دون تطبيق عملي',
          'يغني تماماً عن متابعة الأداء والنتائج',
        ],
        correctIndex: 0,
        explanationEn: 'Every topic in $courseName equips you with criteria to compare and justify choices.',
        explanationAr: 'كل موضوع في $courseName يمنحك معايير واضحة للمفاضلة بين البدائل وتبرير القرار.',
      ),
      QuizQuestion(
        questionEn: 'In a case study involving "$cleanTopic", what should you identify first?',
        questionAr: 'في دراسة حالة تتعلق بموضوع "$cleanTopic"، ما الذي يجب تحديده أولاً؟',
        optionsEn: const [
          'Core problem statement, constraints, and available data',
          'Final formatting of the cover page',
          'Unrelated historical trivia',
          'Conclusions before reading the scenario',
        ],
        optionsAr: const [
          'تحديد المشكلة الأساسية والقيود والبيانات المتاحة',
          'تنسيق صفحة الغلاف النهائية',
          'معلومات تاريخية غير مرتبطة بالحالة',
          'كتابة الاستنتاجات قبل قراءة الحالة',
        ],
        correctIndex: 0,
        explanationEn: 'Defining the problem, constraints, and data prevents off-target analysis.',
        explanationAr: 'تحديد المشكلة والقيود والبيانات يمنع الانحراف عن المطلوب في التحليل.',
      ),
      QuizQuestion(
        questionEn: 'What distinguishes a $difficulty-level answer on "$cleanTopic" in $courseCode?',
        questionAr: 'ما الذي يميز الإجابة المتقنة في "$cleanTopic" بمقرر $courseCode (مستوى $difficulty)؟',
        optionsEn: const [
          'Linking theory directly to a concrete example or calculation',
          'Repeating the question prompt word for word',
          'Listing unrelated keywords without explanation',
          'Using vague statements without justification',
        ],
        optionsAr: const [
          'ربط المفهوم النظري بمثال تطبيقي أو خطوات تحليلية واضحة',
          'إعادة صياغة رأس السؤال كما هو',
          'سرد مصطلحات غير مترابطة بدون شرح',
          'استخدام عبارات عامة بدون تبرير علمي',
        ],
        correctIndex: 0,
        explanationEn: 'Connecting concepts to concrete examples demonstrates genuine comprehension.',
        explanationAr: 'ربط المفهوم بمثال أو خطوات واضحة يثبت الفهم الحقيقي للمادة.',
      ),
      QuizQuestion(
        questionEn: 'If two approaches in "$cleanTopic" yield different results, what is the best next step?',
        questionAr: 'إذا أعطت طريقتان في "$cleanTopic" نتيجتين مختلفتين، ما الخطوة الأنسب؟',
        optionsEn: const [
          'Check input assumptions, units, and scope of each approach',
          'Pick the longer answer at random',
          'Discard all data and start over blindly',
          'Ignore the discrepancy in the final report',
        ],
        optionsAr: const [
          'مراجعة الافتراضات والمدخلات ونطاق تطبيق كل طريقة',
          'اختيار الإجابة الأطول عشوائياً',
          'حذف كل البيانات والبدء دون مراجعة',
          'تجاهل الاختلاف في التقرير النهائي',
        ],
        correctIndex: 0,
        explanationEn: 'Comparing assumptions and scope explains why methods diverge.',
        explanationAr: 'مراجعة الافتراضات ونطاق التطبيق تكشف سبب اختلاف النتائج بدقة.',
      ),
      QuizQuestion(
        questionEn: 'Why is validating outputs essential in "$cleanTopic" ($courseCode)?',
        questionAr: 'لماذا يُعد التحقق من صحة المخرجات أساسياً في "$cleanTopic" ($courseCode)؟',
        optionsEn: const [
          'To catch logic or data errors before decisions are made',
          'To increase report length unnecessarily',
          'To delay project milestones',
          'To avoid using course terminology',
        ],
        optionsAr: const [
          'لاكتشاف أخطاء المنطق أو البيانات قبل اتخاذ القرار',
          'لزيادة عدد صفحات التقرير دون فائدة',
          'لتأخير مواعيد التسليم',
          'لتجنب استخدام مصطلحات المقرر',
        ],
        correctIndex: 0,
        explanationEn: 'Early validation prevents compounding errors in subsequent stages.',
        explanationAr: 'التحقق المبكر يمنع تراكم الأخطاء في المراحل اللاحقة.',
      ),
      QuizQuestion(
        questionEn: 'Which resource combination best supports mastering "$cleanTopic" in $courseCode?',
        questionAr: 'أي مزيج من المصادر يدعم إتقان "$cleanTopic" في $courseCode بشكل أفضل؟',
        optionsEn: const [
          'Lecture summary + solved examples + self-quiz drills',
          'Only reading the table of contents',
          'Memorizing one example without understanding why it works',
          'Skipping practice until exam morning',
        ],
        optionsAr: const [
          'ملخص المحاضرة + أمثلة محلولة + اختبارات قياس ذاتية',
          'قراءة الفهرس فقط',
          'حفظ مثال واحد دون فهم خطواته',
          'تأجيل التطبيق حتى صباح الامتحان',
        ],
        correctIndex: 0,
        explanationEn: 'Combining summaries, worked examples, and self-testing covers both theory and application.',
        explanationAr: 'الجمع بين الملخص والأمثلة والاختبار الذاتي يغطي الفهم والتطبيق معاً.',
      ),
      QuizQuestion(
        questionEn: 'Before submitting an assignment on "$cleanTopic" in $courseCode, what should you verify?',
        questionAr: 'قبل تسليم تكليف حول "$cleanTopic" في $courseCode، ما الذي يجب التأكد منه؟',
        optionsEn: const [
          'Completeness against rubric, clarity, and accurate citations/calculations',
          'Only that the file name is short',
          'Removing all explanations from the solution',
          'Submitting an unreviewed first draft',
        ],
        optionsAr: const [
          'استيفاء عناصر التقييم، ووضوح العرض، ودقة الحسابات أو المراجع',
          'أن يكون اسم الملف قصيراً فقط',
          'حذف جميع التفسيرات من الحل',
          'تسليم المسودة الأولى دون مراجعة',
        ],
        correctIndex: 0,
        explanationEn: 'Checking against rubric and verifying calculations secures full coursework marks.',
        explanationAr: 'المراجعة مقابل معايير التقييم تضمن عدم ضياع درجات أعمال السنة.',
      ),
    ];

    pool.addAll(templates);
    pool.shuffle(rng);

    // Shuffle options per question while keeping correctIndex accurate.
    final selected = pool.take(10).map((q) {
      final indices = [0, 1, 2, 3]..shuffle(rng);
      final newCorrect = indices.indexOf(q.correctIndex);
      return QuizQuestion(
        questionEn: q.questionEn,
        questionAr: q.questionAr,
        optionsEn: [for (final i in indices) q.optionsEn[i]],
        optionsAr: [for (final i in indices) q.optionsAr[i]],
        correctIndex: newCorrect,
        explanationEn: q.explanationEn,
        explanationAr: q.explanationAr,
      );
    }).toList();

    return selected;
  }
}

class LectureQuizAiModal extends StatefulWidget {
  final String courseCode;
  final String courseName;
  final AcademicProfileState? profileState;

  const LectureQuizAiModal({
    super.key,
    this.courseCode = 'MGT101',
    this.courseName = 'Principles of Management',
    this.profileState,
  });

  static void show(
    BuildContext context, {
    String courseCode = 'MGT101',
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
      builder: (_) => LectureQuizAiModal(
        courseCode: courseCode,
        courseName: courseName,
        profileState: resolved,
      ),
    );
  }

  @override
  State<LectureQuizAiModal> createState() => _LectureQuizAiModalState();
}

class _LectureQuizAiModalState extends State<LectureQuizAiModal> {
  late String _selectedCode;
  late String _selectedName;
  final _topicCtrl = TextEditingController();
  String _difficulty = 'متوسط';
  int _runSeed = 1;

  bool _isLoading = true;
  bool _isAiResult = false;

  int _currentQuestionIndex = 0;
  int? _selectedOptionIndex;
  bool _isSubmitted = false;
  int _score = 0;
  bool _isFinished = false;
  List<QuizQuestion> _questions = const [];

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.courseCode;
    _selectedName = widget.courseName;
    _generateQuiz();
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateQuiz() async {
    setState(() {
      _isLoading = true;
      _currentQuestionIndex = 0;
      _selectedOptionIndex = null;
      _isSubmitted = false;
      _score = 0;
      _isFinished = false;
    });

    final topic = _topicCtrl.text.trim();
    final profile = widget.profileState ?? const AcademicProfileState();
    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'lecture_quiz',
      profile: profile,
      input: {
        'courseCode': _selectedCode,
        'courseName': _selectedName,
        'topic': topic.isEmpty ? _selectedName : topic,
        'difficulty': _difficulty,
        'runSeed': _runSeed,
      },
    );

    if (!mounted) return;
    final parsed = _parseAiQuestions(res);
    if (parsed.isNotEmpty) {
      setState(() {
        _questions = parsed.take(10).toList();
        _isAiResult = true;
        _isLoading = false;
      });
      return;
    }

    final local = LocalQuizGenerator.generate(
      courseCode: _selectedCode,
      courseName: _selectedName,
      topic: topic,
      difficulty: _difficulty,
      runSeed: _runSeed,
    );
    setState(() {
      _questions = local;
      _isAiResult = false;
      _isLoading = false;
    });
  }

  List<QuizQuestion> _parseAiQuestions(Map<String, dynamic>? res) {
    if (res == null || res['questions'] is! List) return const [];
    final out = <QuizQuestion>[];
    for (final raw in res['questions'] as List) {
      if (raw is! Map) continue;
      final qText = raw['question']?.toString().trim() ?? '';
      final optsRaw = raw['options'];
      if (qText.isEmpty || optsRaw is! List || optsRaw.length < 2) continue;
      final opts = optsRaw.map((e) => e.toString().trim()).toList();
      final idxRaw = raw['correctIndex'];
      final idx = (idxRaw is int ? idxRaw : int.tryParse('$idxRaw') ?? 0)
          .clamp(0, opts.length - 1);
      final exp = raw['explanation']?.toString().trim() ?? '';
      out.add(
        QuizQuestion(
          questionEn: qText,
          questionAr: qText,
          optionsEn: opts,
          optionsAr: opts,
          correctIndex: idx,
          explanationEn: exp,
          explanationAr: exp,
        ),
      );
    }
    return out;
  }

  void _regenerate() {
    _runSeed++;
    _generateQuiz();
  }

  void _submitAnswer() {
    if (_selectedOptionIndex == null) return;
    setState(() {
      _isSubmitted = true;
      if (_selectedOptionIndex ==
          _questions[_currentQuestionIndex].correctIndex) {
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
      setState(() => _isFinished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final profile = widget.profileState;
    final courses = profile != null
        ? AnalyticsToolsHelper.studentCourses(profile)
        : const [];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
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
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.quiz_outlined,
                    color: AppColors.primaryRoyalBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isArabic ? 'مولد أسئلة المحاضرات' : 'Lecture-to-Quiz AI',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ToolSourceBadge(
                  isAi: _isAiResult,
                  isArabic: isArabic,
                  isLoading: _isLoading,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Course + Topic + Difficulty controls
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
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            TextField(
              controller: _topicCtrl,
              decoration: InputDecoration(
                isDense: true,
                hintText: isArabic
                    ? 'اكتب موضوع المحاضرة أو الصق ملخصاً (مثال: Normalization 3NF)'
                    : 'Enter lecture topic or paste notes...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    children: ['أساسي', 'متوسط', 'متقدم'].map((d) {
                      final selected = _difficulty == d;
                      return ChoiceChip(
                        label: Text(d, style: const TextStyle(fontSize: 11)),
                        selected: selected,
                        selectedColor: AppColors.primaryRoyalBlue,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppColors.textMain,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) => setState(() => _difficulty = d),
                      );
                    }).toList(),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _regenerate,
                  icon: const Icon(Icons.auto_awesome, size: 16),
                  label: Text(
                    isArabic ? 'توليد 10 أسئلة' : 'Generate 10',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryRoyalBlue,
                  ),
                ),
              )
            else if (_questions.isEmpty)
              Text(
                isArabic
                    ? 'اضغط توليد لإنشاء 10 أسئلة جديدة.'
                    : 'Tap Generate to create 10 questions.',
              )
            else if (_isFinished)
              _buildResultView(isArabic)
            else
              _buildQuizView(isArabic),
          ],
        ),
      ),
    );
  }

  Widget _buildQuizView(bool isArabic) {
    final q = _questions[_currentQuestionIndex];
    final options = q.getOptions(isArabic);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$_selectedCode • $_selectedName',
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_currentQuestionIndex + 1} / ${_questions.length}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryRoyalBlue,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.scaffoldBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Text(
            q.getQuestion(isArabic),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 12),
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
              onTap: _isSubmitted
                  ? null
                  : () => setState(() => _selectedOptionIndex = idx),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: _isSubmitted && isCorrect
                          ? AppColors.emeraldGreen
                          : _isSubmitted && isSelected
                              ? AppColors.destructiveRed
                              : isSelected
                                  ? AppColors.primaryRoyalBlue
                                  : AppColors.surfaceSecondary,
                      child: Text(
                        String.fromCharCode(65 + idx),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected || (_isSubmitted && isCorrect)
                              ? Colors.white
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        options[idx],
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        if (_isSubmitted && q.getExplanation(isArabic).isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Text(
              q.getExplanation(isArabic),
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF166534)),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ElevatedButton(
            onPressed: _selectedOptionIndex == null
                ? null
                : (_isSubmitted ? _nextQuestion : _submitAnswer),
            child: Text(
              _isSubmitted
                  ? (_currentQuestionIndex < _questions.length - 1
                      ? (isArabic ? 'السؤال التالي' : 'Next Question')
                      : (isArabic ? 'عرض النتيجة' : 'See Result'))
                  : (isArabic ? 'تأكيد الإجابة' : 'Check Answer'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultView(bool isArabic) {
    final pct = (_score / _questions.length * 100).round();
    return Column(
      children: [
        const SizedBox(height: 10),
        Icon(
          pct >= 70 ? Icons.emoji_events_outlined : Icons.school_outlined,
          size: 48,
          color: pct >= 70 ? AppColors.emeraldGreen : AppColors.primaryRoyalBlue,
        ),
        const SizedBox(height: 8),
        Text(
          '$_score / ${_questions.length} ($pct%)',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _regenerate,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  isArabic ? 'توليد 10 أسئلة جديدة' : 'New 10 Questions',
                ),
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
    );
  }
}
