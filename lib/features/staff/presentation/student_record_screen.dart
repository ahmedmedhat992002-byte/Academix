import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/university_database_service.dart';
import '../../../shared/widgets/course_attendance_list.dart';
import '../../onboarding/data/eelu_courses_catalog.dart';
import 'student_warning_form.dart';

class StudentRecordScreen extends StatefulWidget {
  const StudentRecordScreen({super.key, required this.student});
  final Map<String, dynamic> student;
  @override
  State<StudentRecordScreen> createState() => _StudentRecordScreenState();
}

typedef _Rows = List<Map<String, dynamic>>;

class _StudentRecordScreenState extends State<StudentRecordScreen> {
  String get _owner => (widget.student['owner'] ?? widget.student['id'] ?? 'student').toString();
  SupabaseClient? get _client => (!SupabaseConfig.demo) ? SupabaseConfig.client : null;

  late Future<Map<String, dynamic>?> _profile = _fetchProfile();
  late Future<_Rows> _attendance = _fetchAttendance();
  late Future<Map<String, dynamic>?> _review = _fetchReview();
  late Future<(_Rows, _Rows)> _courseData = _getCourseData();

  Future<Map<String, dynamic>?> _fetchProfile() async {
    final client = _client;
    if (client != null && widget.student['owner'] != null) {
      try {
        final row = await client.from('academic_profiles').select('profile').eq('owner', _owner).maybeSingle();
        if (row != null) return row;
      } catch (_) {}
    }
    return UniversityDatabaseService.instance.getStudentProfile(_owner);
  }

  Future<_Rows> _fetchAttendance() async {
    final client = _client;
    if (client != null && widget.student['owner'] != null) {
      try {
        final rows = await client.from('course_attendance').select().eq('owner', _owner).order('course');
        if (rows.isNotEmpty) return rows;
      } catch (_) {}
    }
    return UniversityDatabaseService.instance.getStudentAttendance(_owner, widget.student['courses']);
  }

  Future<Map<String, dynamic>?> _fetchReview() async {
    final client = _client;
    if (client != null && widget.student['owner'] != null) {
      try {
        final row = await client.from('student_reviews').select().eq('owner', _owner).maybeSingle();
        if (row != null) return row;
      } catch (_) {}
    }
    final note = await UniversityDatabaseService.instance.getAdvisorGuidance(_owner);
    return {
      'status': widget.student['status'] ?? 'Pending Approval',
      'note': note ?? widget.student['notes'] ?? '',
      'revision_reason': widget.student['revision_reason'] ?? '',
      'revision_course': widget.student['revision_course'] ?? '',
      'replacement_course': widget.student['replacement_course'] ?? '',
    };
  }

  Future<_Rows> _loadRows(String table, String timestamp) async {
    final client = _client;
    if (client != null && widget.student['owner'] != null) {
      try {
        final all = <Map<String, dynamic>>[];
        for (var start = 0;; start += 100) {
          final rows = await client
              .from(table)
              .select()
              .eq('owner', _owner)
              .order(timestamp, ascending: false)
              .order('id')
              .range(start, start + 99);
          all.addAll(rows);
          if (rows.length < 100) return all;
        }
      } catch (_) {}
    }
    if (table == 'course_assessments') {
      return UniversityDatabaseService.instance.getCourseAssessments(_owner);
    } else {
      return UniversityDatabaseService.instance.getCourseWarnings(_owner);
    }
  }

  Future<(_Rows, _Rows)> _getCourseData() => (
    _loadRows('course_assessments', 'recorded_at'),
    _loadRows('course_warnings', 'created_at'),
  ).wait;

  void _refresh() => setState(() {
    _profile = _fetchProfile();
    _attendance = _fetchAttendance();
    _review = _fetchReview();
    _courseData = _getCourseData();
  });

  Future<void> _edit(
    String course,
    _Rows marks, {
    required bool warning,
    Map<String, dynamic>? mark,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StudentWarningForm(
        owner: _owner,
        course: course,
        warning: warning,
        marks: marks,
        mark: mark,
      ),
    );
    if (saved == true && mounted) {
      setState(() => _courseData = _getCourseData());
    }
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _result<T>(Future<T> future, Widget Function(T) render, bool ar) =>
      FutureBuilder<T>(
        future: future,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snap.hasError) {
            return TextButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
              label: Text(
                ar
                    ? 'تعذّر تحميل هذا الجزء. أعد المحاولة'
                    : 'Could not load this section. Retry',
              ),
            );
          }
          return render(snap.data as T);
        },
      );

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final s = widget.student;
    final active = List<String>.from(s['courses'] ?? []);
    return Scaffold(
      appBar: AppBar(
        title: Text(s['name']?.toString() ?? (ar ? 'سجل الطالب' : 'Student Record')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: ar ? 'تحديث' : 'Refresh',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text([s['id'], s['email']].whereType<String>().join(' • ')),
          Text([s['level'], s['major'], 'GPA ${s['gpa'] ?? '—'}'].join(' • ')),
          _section(ar ? 'السجل الأكاديمي' : 'Academic record'),
          _result(_profile, (row) {
            final p = row?['profile'] as Map?;
            if (p == null) {
              return Text(
                ar
                    ? 'لا يوجد ملف أكاديمي محفوظ'
                    : 'No academic profile on file',
              );
            }
            final grades = (p['passedCoursesWithGrades'] as Map?) ?? {};
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final field in [
                  ('degreeProgram', ar ? 'البرنامج' : 'Program'),
                  ('minorDepartment', ar ? 'التخصص الفرعي' : 'Minor'),
                  ('currentSemesterNumber', ar ? 'الفصل الدراسي' : 'Semester'),
                  ('academicAdvisor', ar ? 'المرشد المسجل' : 'Listed advisor'),
                ])
                  if (p[field.$1]?.toString().trim().isNotEmpty == true)
                    Text('${field.$2} · ${p[field.$1]}'),
                _section(
                  ar
                      ? 'تقديرات المقررات المدخلة في الملف'
                      : 'Course grades entered in the profile',
                ),
                if (grades.isEmpty)
                  Text(
                    ar ? 'لا توجد تقديرات مسجلة' : 'No course grades recorded',
                  ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final entry in grades.entries)
                      Chip(label: Text('${entry.key} · ${entry.value}')),
                  ],
                ),
              ],
            );
          }, ar),
          _section(ar ? 'قرار التسجيل' : 'Registration review'),
          _result(
            _review,
            (row) => Text(
              row == null
                  ? (ar ? 'بانتظار المراجعة' : 'Pending review')
                  : [
                          row['status'],
                          row['revision_course'],
                          row['replacement_course'],
                          row['revision_reason'],
                          row['note'],
                        ]
                        .whereType<String>()
                        .where((x) => x.isNotEmpty)
                        .join(' • '),
            ),
            ar,
          ),
          _section(ar ? 'الحضور حسب المادة' : 'Attendance by course'),
          _result(
            _attendance,
            (rows) => rows.isEmpty
                ? Text(ar ? 'لا توجد سجلات حضور' : 'No attendance recorded')
                : CourseAttendanceList(rows: rows, ar: ar),
            ar,
          ),
          _section(
            ar
                ? 'درجات التقييمات والإنذارات'
                : 'Assessment scores and warnings',
          ),
          _result(_courseData, (data) {
            final assessments = data.$1;
            final warnings = data.$2;
            final codes = {
              ...active,
              ...assessments.map((e) => (e['course'] ?? '').toString()).where((c) => c.isNotEmpty),
              ...warnings.map((e) => (e['course'] ?? '').toString()).where((c) => c.isNotEmpty),
            };
            return Column(
              children: [
                if (codes.isEmpty)
                  Text(
                    ar
                        ? 'لا توجد مقررات أو تقييمات مسجّلة'
                        : 'No courses or assessments recorded',
                  ),
                for (final code in codes)
                  Builder(
                    builder: (_) {
                      final course = EeluCoursesCatalog.allCourses
                          .where((c) => c.code == code)
                          .firstOrNull;
                      final marks = assessments
                          .where((m) => m['course'] == code)
                          .toList();
                      final currentMarks = marks
                          .where((m) => m['is_current'] != false)
                          .toList();
                      final notices = warnings.where(
                        (n) => n['course'] == code,
                      );
                      return Card(
                        child: ExpansionTile(
                          title: Text(
                            '$code • ${(ar ? course?.nameAr : course?.nameEn) ?? code}',
                          ),
                          subtitle: Text(
                            ar
                                ? 'تقييمات ${marks.length} • إنذارات ${notices.length}'
                                : '${marks.length} assessments • ${notices.length} warnings',
                          ),
                          childrenPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          children: [
                            for (final m in marks)
                              ListTile(
                                title: Text((m['title'] ?? '').toString()),
                                subtitle: m['is_current'] == false
                                    ? Text(
                                        ar
                                            ? 'محاولة سابقة'
                                            : 'Previous registration',
                                      )
                                    : null,
                                trailing: Text(
                                  '${m['score']} / ${m['max_score']}',
                                ),
                                onTap:
                                    active.contains(code) &&
                                        m['is_current'] != false
                                    ? () => _edit(
                                        code,
                                        marks,
                                        warning: false,
                                        mark: m,
                                      )
                                    : null,
                              ),
                            if (active.contains(code))
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.add),
                                    label: Text(
                                      ar ? 'تسجيل درجة' : 'Record score',
                                    ),
                                    onPressed: () =>
                                        _edit(code, marks, warning: false),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(
                                      Icons.notification_important_outlined,
                                    ),
                                    label: Text(
                                      ar ? 'إرسال إنذار' : 'Send warning',
                                    ),
                                    onPressed:
                                        currentMarks.any(
                                          (m) => m['score'] < m['max_score'],
                                        )
                                        ? () => _edit(
                                            code,
                                            currentMarks,
                                            warning: true,
                                          )
                                        : null,
                                  ),
                                ],
                              ),
                            for (final n in notices)
                              ListTile(
                                leading: const Icon(
                                  Icons.notifications_outlined,
                                ),
                                title: Text((n['message'] ?? '').toString()),
                                subtitle: Text(
                                  [
                                    if (n['created_at'] != null)
                                      n['created_at'].toString().split('T').first,
                                    if (n['evidence'] is List)
                                      for (final e in n['evidence'] as List)
                                        if (e is Map)
                                          '${e['title'] ?? ''}: ${e['score'] ?? ''}/${e['max_score'] ?? ''}',
                                  ].join(' • '),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            );
          }, ar),
        ],
      ),
    );
  }
}
