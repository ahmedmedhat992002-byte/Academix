import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/analytics_tools_helper.dart';
import '../../data/gemini_chat_service.dart';
import 'tool_source_badge.dart';

class RescueStep {
  final String day;
  final String title;
  final String desc;
  const RescueStep({
    required this.day,
    required this.title,
    required this.desc,
  });
}

class DropRiskRescueModal extends StatefulWidget {
  final String courseCode;
  final String courseName;
  final double currentScore;
  final AcademicProfileState? profileState;

  const DropRiskRescueModal({
    super.key,
    this.courseCode = 'MGT101',
    this.courseName = 'Principles of Management',
    double? currentScore,
    double? currentCourseworkGrade,
    this.profileState,
  }) : currentScore = currentScore ?? currentCourseworkGrade ?? 25.0;

  static void show(
    BuildContext context, {
    String courseCode = 'MGT101',
    String courseName = 'Principles of Management',
    double? currentScore,
    double? currentCourseworkGrade,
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
      builder: (_) => DropRiskRescueModal(
        courseCode: courseCode,
        courseName: courseName,
        currentScore: currentScore ?? currentCourseworkGrade,
        profileState: resolved,
      ),
    );
  }

  @override
  State<DropRiskRescueModal> createState() => _DropRiskRescueModalState();
}

class _DropRiskRescueModalState extends State<DropRiskRescueModal> {
  late String _selectedCode;
  late String _selectedName;
  late double _courseworkScore;
  int _missedLectures = 2;
  int _missingTasks = 1;

  bool _loadingAi = false;
  bool _isAiResult = false;
  String? _aiSummary;
  List<RescueStep>? _aiSteps;

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.courseCode;
    _selectedName = widget.courseName;
    _courseworkScore = widget.currentScore.clamp(0.0, 50.0);
    _analyze();
  }

  Future<void> _analyze() async {
    final profile = widget.profileState ?? const AcademicProfileState();
    final exam = AnalyticsToolsHelper.upcomingExamForCourse(_selectedCode);
    final daysLeft = AnalyticsToolsHelper.daysUntilExam(exam);

    setState(() => _loadingAi = true);
    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'stumbling_rescue',
      profile: profile,
      input: {
        'courseCode': _selectedCode,
        'courseName': _selectedName,
        'courseworkOutOf50': _courseworkScore,
        'missedLectures': _missedLectures,
        'missingAssignments': _missingTasks,
        'daysUntilExam': daysLeft,
      },
    );
    if (!mounted) return;
    if (res != null && res['steps'] is List) {
      final steps = <RescueStep>[];
      for (final raw in res['steps'] as List) {
        if (raw is! Map) continue;
        final t = raw['title']?.toString().trim() ?? '';
        final d = raw['desc']?.toString().trim() ?? '';
        final day = raw['day']?.toString().trim() ?? '';
        if (t.isNotEmpty && d.isNotEmpty) {
          steps.add(RescueStep(day: day, title: t, desc: d));
        }
      }
      if (steps.isNotEmpty) {
        setState(() {
          _loadingAi = false;
          _isAiResult = true;
          _aiSummary = res['summary']?.toString().trim();
          _aiSteps = steps;
        });
        return;
      }
    }

    setState(() {
      _loadingAi = false;
      _isAiResult = false;
      _aiSummary = null;
      _aiSteps = null;
    });
  }

  int _computeRiskPercent(AcademicProfileState profile, int? daysLeft) {
    int risk = 20;
    if (_courseworkScore < 20) {
      risk += 35;
    } else if (_courseworkScore < 30) {
      risk += 20;
    } else if (_courseworkScore >= 40) {
      risk -= 10;
    }
    risk += (_missedLectures * 4).clamp(0, 28);
    risk += (_missingTasks * 6).clamp(0, 24);
    if (profile.passedCoursesWithGrades.isNotEmpty &&
        profile.cumulativeGpa < 2.0) {
      risk += 15;
    }
    if (profile.approvedTermCourseCodes.length > 5) risk += 8;
    if (profile.rejectedTermCourseCodes.isNotEmpty) risk += 5;
    if (daysLeft != null && daysLeft <= 7) risk += 10;
    return risk.clamp(10, 96);
  }

  List<RescueStep> _localSteps(
    bool ar,
    AcademicProfileState profile,
    int? daysLeft,
    String? examDateText,
  ) {
    final steps = <RescueStep>[];
    if (_missedLectures > 0) {
      steps.add(
        RescueStep(
          day: ar ? 'الخطوة 1' : 'Step 1',
          title: ar
              ? 'تعويض $_missedLectures محاضرة فائتة في $_selectedCode'
              : 'Catch up $_missedLectures missed lectures in $_selectedCode',
          desc: ar
              ? 'ابدأ بملخصات المحاضرات الفائتة وحل تطبيقاً واحداً على كل محاضرة قبل الانتقال للتالي.'
              : 'Review missed lecture summaries and solve one drill per lecture.',
        ),
      );
    }
    if (_missingTasks > 0) {
      steps.add(
        RescueStep(
          day: ar ? 'الخطوة 2' : 'Step 2',
          title: ar
              ? 'إغلاق $_missingTasks تكليفات/كويزات ناقصة'
              : 'Complete $_missingTasks missing tasks',
          desc: ar
              ? 'أعمال السنة الحالية (${_courseworkScore.toStringAsFixed(0)}/50) يمكن رفعها بالتنسيق الفوري لتسليم المطلوب.'
              : 'Boost coursework (${_courseworkScore.toStringAsFixed(0)}/50) by submitting pending tasks.',
        ),
      );
    }
    steps.add(
      RescueStep(
        day: daysLeft != null
            ? (ar ? 'متبقي $daysLeft يوم' : '$daysLeft days left')
            : (ar ? 'مرحلة التثبيت' : 'Consolidation'),
        title: ar
            ? 'مراجعة نماذج $_selectedCode${examDateText != null ? ' قبل $examDateText' : ''}'
            : 'Past exam drills for $_selectedCode',
        desc: ar
            ? (examDateText != null
                ? 'امتحانك محدد في $examDateText؛ خصص آخر يومين لحل نماذج كاملة بالوقت.'
                : 'لم يُنشر موعد الامتحان بعد؛ خصص جلسة أسبوعية لحل أسئلة شاملة.')
            : 'Run timed past-paper drills on core $_selectedCode topics.',
      ),
    );
    if (profile.pendingTermCourseCodes.isNotEmpty) {
      steps.add(
        RescueStep(
          day: ar ? 'متابعة إدارية' : 'Admin Check',
          title: ar
              ? 'متابعة ${profile.pendingTermCourseCodes.length} مقرر قيد الاعتماد'
              : 'Follow up ${profile.pendingTermCourseCodes.length} pending courses',
          desc: ar
              ? 'تأكد من اعتماد المرشد لمقرراتك حتى لا يتأثر جدولك أو حضورك.'
              : 'Confirm advisor approval so your schedule stays clear.',
        ),
      );
    }
    return steps;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final profile = widget.profileState ?? const AcademicProfileState();
    final courses = AnalyticsToolsHelper.studentCourses(profile);

    final exam = AnalyticsToolsHelper.upcomingExamForCourse(_selectedCode);
    final daysLeft = AnalyticsToolsHelper.daysUntilExam(exam);
    final examDateText = exam != null
        ? '${exam.date.day}/${exam.date.month}/${exam.date.year}'
        : null;

    final riskPct = _computeRiskPercent(profile, daysLeft);
    final riskColor = riskPct >= 70
        ? AppColors.destructiveRed
        : riskPct >= 45
            ? AppColors.warningAmber
            : AppColors.emeraldGreen;
    final riskLabel = isArabic
        ? (riskPct >= 70
            ? 'خطر مرتفع ($riskPct%)'
            : riskPct >= 45
                ? 'خطر متوسط ($riskPct%)'
                : 'وضع مستقر ($riskPct%)')
        : (riskPct >= 70
            ? 'High Risk ($riskPct%)'
            : riskPct >= 45
                ? 'Moderate Risk ($riskPct%)'
                : 'Stable ($riskPct%)');

    final steps =
        _aiSteps ?? _localSteps(isArabic, profile, daysLeft, examDateText);
    final summary = _aiSummary ??
        (isArabic
            ? 'تقييم $_selectedCode: أعمال السنة ${_courseworkScore.toStringAsFixed(0)}/50، محاضرات فائتة $_missedLectures، تكليفات ناقصة $_missingTasks${daysLeft != null ? '، متبقي $daysLeft يوم على الامتحان' : '، موعد الامتحان غير منشور بعد'}.'
            : '$_selectedCode status: coursework ${_courseworkScore.toStringAsFixed(0)}/50, $_missedLectures missed lectures, $_missingTasks missing tasks.');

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
                Expanded(
                  child: Text(
                    isArabic ? 'إنذار التعثر والإنقاذ' : 'Stumbling Warning & Rescue',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                ),
                ToolSourceBadge(
                  isAi: _isAiResult,
                  isArabic: isArabic,
                  isLoading: _loadingAi,
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (courses.isNotEmpty) ...[
              if (!AnalyticsToolsHelper.hasRegisteredCourses(profile))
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
                        .map(
                          (c) => DropdownMenuItem(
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
              const SizedBox(height: 10),
            ],

            // Inputs
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isArabic ? 'أعمال السنة الحالية (/50):' : 'Coursework (/50):',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_courseworkScore.toStringAsFixed(0)} / 50',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            Slider(
              value: _courseworkScore,
              min: 0,
              max: 50,
              divisions: 50,
              activeColor: AppColors.primaryRoyalBlue,
              onChanged: (v) => setState(() => _courseworkScore = v),
            ),

            Row(
              children: [
                Expanded(
                  child: _counterBox(
                    label: isArabic ? 'محاضرات فائتة' : 'Missed Lectures',
                    value: _missedLectures,
                    onDec: _missedLectures > 0
                        ? () => setState(() => _missedLectures--)
                        : null,
                    onInc: _missedLectures < 15
                        ? () => setState(() => _missedLectures++)
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _counterBox(
                    label: isArabic ? 'تكليفات ناقصة' : 'Missing Tasks',
                    value: _missingTasks,
                    onDec: _missingTasks > 0
                        ? () => setState(() => _missingTasks--)
                        : null,
                    onInc: _missingTasks < 10
                        ? () => setState(() => _missingTasks++)
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Alert Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: riskColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: riskColor.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: riskColor, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        riskLabel,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: riskColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    summary,
                    style: const TextStyle(fontSize: 11.5, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Text(
              isArabic ? 'خطة الإنقاذ المخصصة:' : 'Custom Rescue Plan:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),
            ...steps.map(
              (step) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            step.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        if (step.day.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              step.day,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryRoyalBlue,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.desc,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loadingAi ? null : _analyze,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isArabic ? 'تحديث الخطة' : 'Re-analyze'),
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

  Widget _counterBox({
    required String label,
    required int value,
    VoidCallback? onDec,
    VoidCallback? onInc,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline, size: 18),
            onPressed: onDec,
          ),
          Text(
            '$value',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline, size: 18),
            onPressed: onInc,
          ),
        ],
      ),
    );
  }
}
