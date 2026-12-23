import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/analytics_tools_helper.dart';
import '../../data/gemini_chat_service.dart';
import 'tool_source_badge.dart';

class PrerequisiteGapDetectorModal extends StatefulWidget {
  final String currentCourseCode;
  final String currentCourseName;

  const PrerequisiteGapDetectorModal({
    super.key,
    this.currentCourseCode = '',
    this.currentCourseName = '',
  });

  static void show(
    BuildContext context, {
    String currentCourseCode = '',
    String currentCourseName = '',
  }) {
    final profile = context.read<AcademicProfileCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: profile,
        child: PrerequisiteGapDetectorModal(
          currentCourseCode: currentCourseCode,
          currentCourseName: currentCourseName,
        ),
      ),
    );
  }

  @override
  State<PrerequisiteGapDetectorModal> createState() =>
      _PrerequisiteGapDetectorModalState();
}

class _PrerequisiteGapDetectorModalState
    extends State<PrerequisiteGapDetectorModal> {
  late String _selectedCode;
  bool _loadingAi = false;
  bool _isAiResult = false;
  String? _aiVerdict;
  List<String>? _aiRemediation;

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.currentCourseCode;
    if (_selectedCode.isEmpty && AcademixCoursesCatalog.allCourses.isNotEmpty) {
      _selectedCode = AcademixCoursesCatalog.allCourses.first.code;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _analyze();
    });
  }

  Future<void> _analyze() async {
    final profile = context.read<AcademicProfileCubit>().state;
    final course = AcademixCoursesCatalog.allCourses
        .where((c) => c.code == _selectedCode)
        .firstOrNull;
    if (course == null) return;

    final chain = AnalyticsToolsHelper.transitivePrerequisites(course.code);
    final missing = chain.where((c) => !profile.hasPassed(c)).toList();

    setState(() => _loadingAi = true);
    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'prerequisites',
      profile: profile,
      input: {
        'targetCourse': course.code,
        'targetCourseName': course.nameEn,
        'directPrerequisites': course.prerequisites,
        'transitiveChain': chain,
        'missingPrerequisites': missing,
        'completedCredits': profile.completedCredits,
      },
    );
    if (!mounted) return;
    if (res != null && res['verdict'] is String) {
      final remRaw = res['remediation'];
      final rem = remRaw is List
          ? remRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : null;
      setState(() {
        _loadingAi = false;
        _isAiResult = true;
        _aiVerdict = res['verdict'].toString();
        _aiRemediation = rem;
      });
      return;
    }

    setState(() {
      _loadingAi = false;
      _isAiResult = false;
      _aiVerdict = null;
      _aiRemediation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final profile = context.watch<AcademicProfileCubit>().state;
    final allCourses = AcademixCoursesCatalog.allCourses;
    final course = allCourses.where((c) => c.code == _selectedCode).firstOrNull;

    final chain = course == null
        ? const <String>[]
        : AnalyticsToolsHelper.transitivePrerequisites(course.code);
    final directSet = course?.prerequisites.toSet() ?? const <String>{};

    final missingCodes = <String>[];
    final weakCodes = <String>[];
    for (final code in chain) {
      final passed = profile.hasPassed(code);
      final grade = profile.passedCoursesWithGrades[code]?.toUpperCase();
      if (!passed) {
        missingCodes.add(code);
      } else if (grade != null &&
          (grade.startsWith('D') || grade == 'C-')) {
        weakCodes.add(code);
      }
    }

    final localVerdict = course == null
        ? (ar
            ? 'اختر مادة من الكتالوج لتحليل متطلباتها.'
            : 'Choose a catalog course to inspect its prerequisites.')
        : chain.isEmpty
            ? (ar
                ? 'لا توجد متطلبات سابقة لمقرر ${course.code} — يمكنك التسجيل مباشرة.'
                : '${course.code} has no prerequisites — ready to enroll.')
            : missingCodes.isEmpty
                ? (weakCodes.isEmpty
                    ? (ar
                        ? 'مؤهل بالكامل لمقرر ${course.code}: اجتزت جميع المتطلبات (${chain.length}).'
                        : 'Fully eligible for ${course.code}: all ${chain.length} prerequisites passed.')
                    : (ar
                        ? 'مؤهل للمقرر ${course.code} ولكن بتقدير ضعيف في: ${weakCodes.join('، ')}.'
                        : 'Eligible for ${course.code}, with weak foundation in: ${weakCodes.join(', ')}.'))
                : (ar
                    ? 'غير مؤهل حالياً لمقرر ${course.code}: ينقصك ${missingCodes.length} متطلب (${missingCodes.join('، ')}).'
                    : 'Missing ${missingCodes.length} prerequisite(s) for ${course.code}: ${missingCodes.join(', ')}.');

    final localRemediation = <String>[
      if (missingCodes.isNotEmpty)
        ar
            ? 'ابدأ بتسجيل/إتمام المتطلبات المباشرة أولاً: ${course!.prerequisites.where((c) => !profile.hasPassed(c)).join('، ')}'
            : 'Complete direct prerequisites first: ${course!.prerequisites.where((c) => !profile.hasPassed(c)).join(', ')}',
      if (weakCodes.isNotEmpty)
        ar
            ? 'راجع الأساسيات النظرية والعملية في ${weakCodes.join('، ')} قبل بداية الفصل.'
            : 'Review core concepts from ${weakCodes.join(', ')} before term starts.',
      if (course != null &&
          course.code.contains('499') &&
          profile.completedCredits < 85)
        ar
            ? 'مشروع التخرج يتطلب إتمام 85 ساعة معتمدة (المنجز حالياً ${profile.completedCredits} ساعة).'
            : 'Graduation project requires 85 earned credits (currently ${profile.completedCredits}).',
    ];

    final verdict = _aiVerdict ?? localVerdict;
    final remediation = _aiRemediation ?? localRemediation;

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
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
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
                      ar ? 'تحليل المتطلبات السابقة' : 'Prerequisite Gap Analysis',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  ToolSourceBadge(
                    isAi: _isAiResult,
                    isArabic: ar,
                    isLoading: _loadingAi,
                  ),
                ],
              ),
              const SizedBox(height: 12),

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
                    value: course?.code,
                    hint: Text(
                      ar ? 'اختر مقرراً لتحليل متطلباته' : 'Select a course',
                    ),
                    items: allCourses
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.code,
                            child: Text(
                              '${c.code} • ${c.localizedName(ar)}',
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
                      setState(() => _selectedCode = v);
                      _analyze();
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (course != null) ...[
                Text(
                  '${course.code} • ${course.localizedName(ar)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: missingCodes.isEmpty
                        ? const Color(0xFFF0FDF4)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: missingCodes.isEmpty
                          ? const Color(0xFFBBF7D0)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Text(
                    verdict,
                    style: const TextStyle(fontSize: 12, height: 1.4),
                  ),
                ),
                const SizedBox(height: 10),
                if (course.prerequisites.isEmpty)
                  Text(
                    ar
                        ? 'لا توجد متطلبات سابقة لهذا المقرر.'
                        : 'This course has no prerequisites.',
                    style: const TextStyle(fontSize: 12.5),
                  )
                else
                  ...chain.map((code) {
                    final required = allCourses
                        .where((c) => c.code == code)
                        .firstOrNull;
                    final passed = profile.hasPassed(code);
                    final grade = profile.passedCoursesWithGrades[code];
                    final isEnrolled =
                        profile.approvedTermCourseCodes.contains(code);
                    final isPending =
                        profile.pendingTermCourseCodes.contains(code);
                    final isDirect = directSet.contains(code);

                    final statusText = passed
                        ? (ar ? 'تم الاجتياز ($grade)' : 'Passed ($grade)')
                        : isEnrolled
                            ? (ar
                                ? 'مسجل ومعتمد هذا الفصل'
                                : 'Enrolled this term')
                            : isPending
                                ? (ar
                                    ? 'قيد موافقة المرشد'
                                    : 'Pending advisor approval')
                                : (ar
                                    ? 'لم يتم الاجتياز${grade == null ? '' : ' ($grade)'}'
                                    : 'Not passed${grade == null ? '' : ' ($grade)'}');

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        passed
                            ? Icons.check_circle_outline
                            : isEnrolled || isPending
                                ? Icons.hourglass_bottom_rounded
                                : Icons.warning_amber,
                        color: passed
                            ? Colors.teal
                            : isEnrolled
                                ? AppColors.primaryRoyalBlue
                                : Colors.orange,
                      ),
                      title: Text(
                        '$code • ${required?.localizedName(ar) ?? code}${isDirect ? '' : (ar ? ' (متطلب غير مباشر)' : ' (indirect)')}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        statusText,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    );
                  }),
                if (remediation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    ar ? 'خطة سد الفجوات:' : 'Remediation Steps:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...remediation.map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $step',
                        style: const TextStyle(fontSize: 11.5, height: 1.35),
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _loadingAi ? null : _analyze,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(ar ? 'إعادة التحليل' : 'Re-analyze'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(ar ? 'إغلاق' : 'Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
