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

class AssignmentBreakdownModal extends StatefulWidget {
  final String title;
  final AcademicProfileState? profileState;

  const AssignmentBreakdownModal({
    super.key,
    this.title = '',
    this.profileState,
  });

  static void show(
    BuildContext context, {
    String title = '',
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
      builder: (_) => AssignmentBreakdownModal(
        title: title,
        profileState: resolved,
      ),
    );
  }

  @override
  State<AssignmentBreakdownModal> createState() =>
      _AssignmentBreakdownModalState();
}

class _AssignmentBreakdownModalState extends State<AssignmentBreakdownModal> {
  late final TextEditingController _titleCtrl;
  String _selectedCourse = '';
  String _projectType = 'بحث أكاديمي';
  int _teamSize = 1;
  DateTime _deadline = DateTime.now().add(const Duration(days: 14));

  bool _loadingAi = false;
  bool _isAiResult = false;
  late List<AssignmentTaskMilestone> _milestones;

  static const _projectTypes = [
    'بحث أكاديمي',
    'مشروع برمجي / نظام',
    'دراسة حالة / تحليل',
    'عرض تقديمي',
  ];

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(
      text: widget.title.trim().isNotEmpty
          ? widget.title.trim()
          : 'مشروع المقرر الفصلي',
    );
    final profile = widget.profileState;
    if (profile != null) {
      final courses = AnalyticsToolsHelper.studentCourses(profile);
      if (courses.isNotEmpty) _selectedCourse = courses.first.code;
    }
    _milestones = _buildLocalMilestones();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) => '${d.day}/${d.month}';

  List<AssignmentTaskMilestone> _buildLocalMilestones() {
    final now = DateTime.now();
    final totalDays = _deadline.difference(now).inDays.clamp(3, 180);
    final title = _titleCtrl.text.trim().isEmpty
        ? 'المشروع'
        : _titleCtrl.text.trim();
    final teamNoteAr = _teamSize > 1
        ? ' (توزيع الأدوار على $_teamSize أعضاء)'
        : ' (تنفيذ فردي)';
    final teamNoteEn =
        _teamSize > 1 ? ' (split across $_teamSize members)' : ' (solo)';

    final templates = switch (_projectType) {
      'مشروع برمجي / نظام' => [
          ('تحليل المتطلبات وتصميم قاعدة البيانات', 'Requirements & Schema', 4),
          ('بناء الواجهات والمنطق الأساسي', 'Core Implementation & UI', 6),
          ('اختبار الوظائف ومعالجة الأخطاء', 'Testing & Bug Fixes', 4),
          ('التوثيق والعرض النهائي', 'Documentation & Demo', 3),
        ],
      'دراسة حالة / تحليل' => [
          ('تحديد الحالة وجمع البيانات المرجعية', 'Case Scoping & Data', 3),
          ('التحليل المالي والإداري والمقارنة', 'Analytical Comparison', 5),
          ('صياغة التوصيات والبدائل', 'Recommendations & Alternatives', 4),
          ('تنسيق التقرير ومراجعة المصادر', 'Formatting & Proofread', 2),
        ],
      'عرض تقديمي' => [
          ('تحديد المحاور والهيكل الرئيسي', 'Outline & Key Messages', 2),
          ('إعداد المحتوى والبيانات والرسوم', 'Content & Visuals', 4),
          ('تصميم الشرائح وتنسيقها', 'Slide Design', 3),
          ('البروفة وضبط التوقيت', 'Rehearsal & Timing', 2),
        ],
      _ => [
          ('تحديد الإشكالية ومراجعة المراجع العلمية', 'Problem & Literature', 4),
          ('بناء الإطار النظري والتحليل', 'Analysis & Body Sections', 5),
          ('النتائج والمناقشة والتوصيات', 'Findings & Discussion', 4),
          ('التدقيق اللغوي وتنسيق المراجع (PDF)', 'Citations & Final PDF', 3),
        ],
    };

    final count = templates.length;
    final out = <AssignmentTaskMilestone>[];
    for (var i = 0; i < count; i++) {
      final startDay = ((totalDays * i) / count).floor();
      final endDay = ((totalDays * (i + 1)) / count).ceil().clamp(startDay + 1, totalDays);
      final d1 = now.add(Duration(days: startDay));
      final d2 = now.add(Duration(days: endDay));
      final label = '${_fmtDate(d1)} - ${_fmtDate(d2)}';
      final item = templates[i];
      out.add(
        AssignmentTaskMilestone(
          dayLabel: label,
          titleEn: '${item.$2}: $title',
          titleAr: '${item.$1}: $title',
          descriptionEn:
              '${_selectedCourse.isNotEmpty ? '[$_selectedCourse] ' : ''}${item.$2}$teamNoteEn',
          descriptionAr:
              '${_selectedCourse.isNotEmpty ? '[$_selectedCourse] ' : ''}${item.$1}$teamNoteAr',
          estimatedHours: item.$3,
          isCompleted: false,
        ),
      );
    }
    return out;
  }

  Future<void> _generateBreakdown() async {
    final profile = widget.profileState ?? const AcademicProfileState();
    final daysLeft = _deadline.difference(DateTime.now()).inDays.clamp(1, 365);

    setState(() => _loadingAi = true);
    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'project_breaker',
      profile: profile,
      input: {
        'projectTitle': _titleCtrl.text.trim(),
        'courseCode': _selectedCourse,
        'projectType': _projectType,
        'teamSize': _teamSize,
        'deadline':
            '${_deadline.year}-${_deadline.month.toString().padLeft(2, '0')}-${_deadline.day.toString().padLeft(2, '0')}',
        'daysAvailable': daysLeft,
      },
    );
    if (!mounted) return;
    if (res != null && res['milestones'] is List) {
      final list = <AssignmentTaskMilestone>[];
      for (final raw in res['milestones'] as List) {
        if (raw is! Map) continue;
        final t = raw['title']?.toString().trim() ?? '';
        final d = raw['desc']?.toString().trim() ?? '';
        final dateLabel = raw['dateLabel']?.toString().trim() ?? '';
        final hrsRaw = raw['hours'];
        final hrs = hrsRaw is int ? hrsRaw : int.tryParse('$hrsRaw') ?? 3;
        if (t.isNotEmpty) {
          list.add(
            AssignmentTaskMilestone(
              dayLabel: dateLabel.isNotEmpty ? dateLabel : _fmtDate(_deadline),
              titleEn: t,
              titleAr: t,
              descriptionEn: d,
              descriptionAr: d,
              estimatedHours: hrs,
              isCompleted: false,
            ),
          );
        }
      }
      if (list.isNotEmpty) {
        setState(() {
          _milestones = list;
          _isAiResult = true;
          _loadingAi = false;
        });
        return;
      }
    }

    setState(() {
      _milestones = _buildLocalMilestones();
      _isAiResult = false;
      _loadingAi = false;
    });
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline.isAfter(now) ? _deadline : now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _deadline = picked;
        _milestones = _buildLocalMilestones();
        _isAiResult = false;
      });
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

    final completedCount = _milestones.where((m) => m.isCompleted).length;
    final progress =
        _milestones.isEmpty ? 0.0 : completedCount / _milestones.length;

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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.splitscreen_outlined,
                    color: AppColors.primaryRoyalBlue,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isArabic ? 'مفكك المشروعات' : 'Project Breaker',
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
            const SizedBox(height: 12),

            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                isDense: true,
                labelText: isArabic ? 'عنوان المشروع أو التكليف' : 'Project Title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 8),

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
                    value: courses.any((c) => c.code == _selectedCourse)
                        ? _selectedCourse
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
                      if (v != null) setState(() => _selectedCourse = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _projectTypes.map((type) {
                final selected = _projectType == type;
                return ChoiceChip(
                  label: Text(type, style: const TextStyle(fontSize: 11)),
                  selected: selected,
                  selectedColor: AppColors.primaryRoyalBlue,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textMain,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) => setState(() {
                    _projectType = type;
                    _milestones = _buildLocalMilestones();
                    _isAiResult = false;
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDeadline,
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(
                      isArabic
                          ? 'التسليم: ${_deadline.day}/${_deadline.month}/${_deadline.year}'
                          : 'Due: ${_deadline.day}/${_deadline.month}/${_deadline.year}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<int>(
                  value: _teamSize,
                  items: [
                    DropdownMenuItem(
                      value: 1,
                      child: Text(isArabic ? 'فردي (1)' : 'Solo (1)', style: const TextStyle(fontSize: 12)),
                    ),
                    DropdownMenuItem(
                      value: 2,
                      child: Text(isArabic ? 'ثنائي (2)' : 'Pair (2)', style: const TextStyle(fontSize: 12)),
                    ),
                    DropdownMenuItem(
                      value: 4,
                      child: Text(isArabic ? 'فريق (3-5)' : 'Team (3-5)', style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _teamSize = v;
                        _milestones = _buildLocalMilestones();
                        _isAiResult = false;
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            SizedBox(
              height: 42,
              child: ElevatedButton.icon(
                onPressed: _loadingAi ? null : _generateBreakdown,
                icon: const Icon(Icons.auto_awesome, size: 17),
                label: Text(
                  isArabic ? 'تفكيك وجدولة المشروع' : 'Break Down & Schedule',
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Progress Bar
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isArabic ? 'نسبة الإنجاز:' : 'Progress:',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$completedCount / ${_milestones.length} (${(progress * 100).toInt()}%)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryRoyalBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.accentTeal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            ...List.generate(_milestones.length, (idx) {
              final m = _milestones[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: m.isCompleted
                      ? AppColors.scaffoldBackground
                      : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: m.isCompleted
                        ? AppColors.accentTeal
                        : AppColors.borderSubtle,
                  ),
                ),
                child: CheckboxListTile(
                  value: m.isCompleted,
                  activeColor: AppColors.accentTeal,
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isArabic ? m.titleAr : m.titleEn,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            decoration:
                                m.isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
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
                          m.dayLabel,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryRoyalBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${isArabic ? m.descriptionAr : m.descriptionEn} (~${m.estimatedHours}h)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  onChanged: (val) =>
                      setState(() => m.isCompleted = val ?? false),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
