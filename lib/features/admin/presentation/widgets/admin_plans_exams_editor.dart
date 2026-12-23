import 'package:flutter/material.dart';

import '../../../../core/admin/admin_overrides_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../timetable/data/official_exam_schedule.dart';

/// Admin-only editor for major study plans and the exam schedule.
///
/// Reachable only from the Admin dashboard (router-guarded to the Admin
/// role). Edits are saved locally through [AdminOverridesService] and are
/// reflected in catalog/plan lookups and the exam schedule view. Reset
/// buttons restore the bundled catalog / official exam PDF data.
class AdminPlansExamsEditor extends StatefulWidget {
  final bool isArabic;
  const AdminPlansExamsEditor({super.key, required this.isArabic});

  @override
  State<AdminPlansExamsEditor> createState() => _AdminPlansExamsEditorState();
}

class _AdminPlansExamsEditorState extends State<AdminPlansExamsEditor> {
  static const majors = [
    'MIS',
    'E-Commerce',
    'Management',
    'Marketing',
    'Accounting',
    'Finance',
  ];

  String _major = 'Accounting';
  int _year = 1;
  int _semester = 1;

  bool get ar => widget.isArabic;

  List<AcademicCourse> get _planCourses =>
      AcademixCoursesCatalog.getCoursesForSemester(
        year: _year,
        semester: _semester,
        major: _major,
      );

  Future<void> _savePlanCodes(List<String> codes) async {
    await AdminOverridesService.savePlanCodes(_major, _year, _semester, codes);
    if (mounted) setState(() {});
  }

  Future<void> _editCourse(AcademicCourse? existing) async {
    final code = TextEditingController(text: existing?.code ?? '');
    final nameEn = TextEditingController(text: existing?.nameEn ?? '');
    final nameAr = TextEditingController(text: existing?.nameAr ?? '');
    final credits = TextEditingController(text: '${existing?.credits ?? 3}');
    var department = existing?.department ?? _major;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null
              ? (ar ? 'إضافة مقرر' : 'Add course')
              : (ar ? 'تعديل مقرر' : 'Edit course'),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: code,
                enabled: existing == null,
                decoration: const InputDecoration(labelText: 'Code'),
              ),
              TextField(
                controller: nameEn,
                decoration: const InputDecoration(labelText: 'Name (EN)'),
              ),
              TextField(
                controller: nameAr,
                decoration: const InputDecoration(labelText: 'الاسم (عربي)'),
              ),
              TextField(
                controller: credits,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: ar ? 'الساعات المعتمدة' : 'Credit hours',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: department,
                items: [
                  for (final d in [...majors, 'College', 'General'])
                    DropdownMenuItem(value: d, child: Text(d)),
                ],
                onChanged: (v) => department = v ?? department,
                decoration: InputDecoration(
                  labelText: ar ? 'التخصص/القسم' : 'Department',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ar ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    if (saved != true || code.text.trim().isEmpty) return;
    await AdminOverridesService.saveCourse(
      code: code.text.trim().toUpperCase(),
      nameEn: nameEn.text.trim(),
      nameAr: nameAr.text.trim(),
      credits: int.tryParse(credits.text.trim()) ?? 3,
      category: existing?.category ?? 'Major',
      department: department,
      isNew: existing == null,
    );
    if (existing == null) {
      await _savePlanCodes([
        for (final c in _planCourses) c.code,
        code.text.trim().toUpperCase(),
      ]);
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _editExam(OfficialExam? existing, int? index) async {
    final name = TextEditingController(text: existing?.courseName ?? '');
    var date = existing?.date ?? DateTime(2027, 1, 2);
    var session = existing?.session ?? 1;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            existing == null
                ? (ar ? 'إضافة امتحان' : 'Add exam')
                : (ar ? 'تعديل امتحان' : 'Edit exam'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(
                  labelText: ar ? 'اسم المقرر' : 'Course name',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime(2026),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) setLocal(() => date = picked);
                      },
                      child: Text('${date.day}/${date.month}/${date.year}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: session,
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('09:00-11:00')),
                      DropdownMenuItem(value: 3, child: Text('14:00-16:00')),
                    ],
                    onChanged: (v) => setLocal(() => session = v ?? 1),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ar ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ar ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || name.text.trim().isEmpty) return;
    final exams = [...AdminOverridesService.effectiveExams];
    final exam = OfficialExam(
      date: date,
      session: session,
      courseName: name.text.trim(),
    );
    if (index == null) {
      exams.add(exam);
    } else {
      exams[index] = exam;
    }
    await AdminOverridesService.saveExams(exams);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final exams = AdminOverridesService.effectiveExams;
    final plan = _planCourses;
    final planCredits = plan.fold(0, (s, c) => s + c.credits);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          ar ? 'تعديل خطط التخصصات' : 'Edit major study plans',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            DropdownButton<String>(
              value: _major,
              items: [
                for (final m in majors)
                  DropdownMenuItem(value: m, child: Text(m)),
              ],
              onChanged: (v) => setState(() => _major = v ?? _major),
            ),
            DropdownButton<int>(
              value: _year,
              items: [
                for (var y = 1; y <= 4; y++)
                  DropdownMenuItem(
                    value: y,
                    child: Text(ar ? 'سنة $y' : 'Year $y'),
                  ),
              ],
              onChanged: (v) => setState(() => _year = v ?? 1),
            ),
            DropdownButton<int>(
              value: _semester,
              items: [
                DropdownMenuItem(
                  value: 1,
                  child: Text(ar ? 'فصل أول' : 'Semester 1'),
                ),
                DropdownMenuItem(
                  value: 2,
                  child: Text(ar ? 'فصل ثانٍ' : 'Semester 2'),
                ),
              ],
              onChanged: (v) => setState(() => _semester = v ?? 1),
            ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: Text(ar ? 'مقرر جديد' : 'New course'),
              onPressed: () => _editCourse(null),
            ),
            ActionChip(
              avatar: const Icon(Icons.restore, size: 16),
              label: Text(ar ? 'استعادة الخطط الأصلية' : 'Reset plans'),
              onPressed: () async {
                await AdminOverridesService.resetPlansAndCourses();
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          ar
              ? 'مجموع ساعات الفصل: $planCredits'
              : 'Semester credit hours: $planCredits',
          style: const TextStyle(color: AppColors.primaryDark),
        ),
        for (final course in plan)
          Card(
            child: ListTile(
              title: Text(
                '${course.code} — ${ar ? course.nameAr : course.nameEn}',
              ),
              subtitle: Text(
                '${course.credits} ${ar ? 'ساعة' : 'credits'} • ${course.department}',
              ),
              trailing: Wrap(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: ar ? 'تعديل' : 'Edit',
                    onPressed: () => _editCourse(course),
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: ar ? 'إزالة من الفصل' : 'Remove from semester',
                    onPressed: () => _savePlanCodes([
                      for (final c in plan)
                        if (c.code != course.code) c.code,
                    ]),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.destructiveRed,
                    ),
                    tooltip: ar ? 'حذف المقرر' : 'Delete course',
                    onPressed: () async {
                      await AdminOverridesService.deleteCourse(course.code);
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ),
        const Divider(height: 36),
        Row(
          children: [
            Expanded(
              child: Text(
                ar ? 'تعديل جدول الامتحانات' : 'Edit exam schedule',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'draft',
                  label: Text(ar ? 'مسودة' : 'Draft'),
                ),
                ButtonSegment(
                  value: 'published',
                  label: Text(ar ? 'منشور' : 'Published'),
                ),
              ],
              selected: {AdminOverridesService.examsStatus},
              onSelectionChanged: (values) async {
                await AdminOverridesService.saveExams(
                  AdminOverridesService.effectiveExams,
                  status: values.first,
                );
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: Text(ar ? 'امتحان جديد' : 'New exam'),
              onPressed: () => _editExam(null, null),
            ),
            ActionChip(
              avatar: const Icon(Icons.restore, size: 16),
              label: Text(ar ? 'استعادة الجدول الرسمي' : 'Reset to official'),
              onPressed: () async {
                await AdminOverridesService.resetExams();
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < exams.length; i++)
          Card(
            child: ListTile(
              title: Text(exams[i].courseName),
              subtitle: Text(
                '${exams[i].date.day}/${exams[i].date.month}/${exams[i].date.year} • ${exams[i].timeRange}',
              ),
              trailing: Wrap(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editExam(exams[i], i),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.destructiveRed,
                    ),
                    onPressed: () async {
                      final updated = [...exams]..removeAt(i);
                      await AdminOverridesService.saveExams(updated);
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
