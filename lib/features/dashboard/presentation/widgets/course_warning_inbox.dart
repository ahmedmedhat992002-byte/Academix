import 'dart:async';
import 'package:flutter/material.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/services/university_database_service.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';

typedef WarningPageLoader =
    Future<List<Map<String, dynamic>>> Function(int, int);

Future<List<Map<String, dynamic>>> loadStudentCourseWarnings(
  String owner,
  int offset,
  int count,
) async {
  if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
    try {
      final client = SupabaseConfig.client!;
      if (client.auth.currentUser?.id == owner) {
        final rows = await client
            .from('course_warnings')
            .select('id,course,message,evidence,created_at')
            .eq('owner', owner)
            .order('created_at', ascending: false)
            .order('id', ascending: false)
            .range(offset, offset + count - 1)
            .timeout(const Duration(seconds: 20));
        return rows;
      }
    } catch (_) {}
  }
  final all = await UniversityDatabaseService.instance.getCourseWarnings(owner);
  if (offset >= all.length) return [];
  final end = (offset + count).clamp(0, all.length);
  return all.sublist(offset, end);
}

class CourseWarningEntry extends StatefulWidget {
  final String owner;
  final bool arabic;
  final VoidCallback onOpen;
  const CourseWarningEntry({
    super.key,
    required this.owner,
    required this.arabic,
    required this.onOpen,
  });

  @override
  State<CourseWarningEntry> createState() => _CourseWarningEntryState();
}

class _CourseWarningEntryState extends State<CourseWarningEntry> {
  String? _course;
  Timer? _timer;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  Future<void> _refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final rows = await loadStudentCourseWarnings(widget.owner, 0, 1);
      final course = rows.firstOrNull?['course'] as String?;
      if (mounted && course != _course) setState(() => _course = course);
    } catch (_) {
      // The inbox handles failed requests and exposes a retry control.
    } finally {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.arabic;
    return ListTile(
      leading: Icon(
        _course == null
            ? Icons.notifications_outlined
            : Icons.warning_amber_rounded,
      ),
      title: Text(ar ? 'إنذارات المقررات' : 'Course warnings'),
      subtitle: _course == null
          ? null
          : Text(ar ? 'أحدث إنذار • $_course' : 'Latest warning • $_course'),
      trailing: const Icon(Icons.chevron_right),
      onTap: widget.onOpen,
    );
  }
}

class CourseWarningInbox extends StatefulWidget {
  final bool arabic;
  final WarningPageLoader loadPage;

  const CourseWarningInbox({
    super.key,
    required this.arabic,
    required this.loadPage,
  });

  @override
  State<CourseWarningInbox> createState() => _CourseWarningInboxState();
}

class _CourseWarningInboxState extends State<CourseWarningInbox> {
  static const _pageSize = 20;
  final _warnings = <Map<String, dynamic>>[];
  bool _loading = true;
  bool _failed = false;
  bool _more = false;
  bool _lastReset = true;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    _fetch(reset: true);
  }

  Future<void> _fetch({required bool reset}) async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      _lastReset = reset;
      final start = reset ? 0 : _offset;
      final rows = await widget.loadPage(start, _pageSize);
      if (!mounted) return;
      setState(() {
        if (reset) _warnings.clear();
        final ids = _warnings.map((row) => row['id']).toSet();
        _warnings.addAll(rows.where((row) => ids.add(row['id'])));
        _offset = start + rows.length;
        _more = rows.length == _pageSize;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.arabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'إنذارات المقررات' : 'Course warnings'),
        actions: [
          IconButton(
            tooltip: ar ? 'تحديث' : 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : () => _fetch(reset: true),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final warning in _warnings)
              _WarningCard(warning: warning, arabic: ar),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_failed)
              ListTile(
                title: Text(
                  ar
                      ? 'تعذّر تحميل الإنذارات'
                      : 'Could not load course warnings',
                ),
                trailing: TextButton(
                  onPressed: () => _fetch(reset: _lastReset),
                  child: Text(ar ? 'إعادة المحاولة' : 'Retry'),
                ),
              ),
            if (!_loading && !_failed && _warnings.isEmpty)
              ListTile(
                leading: const Icon(Icons.inbox_outlined),
                title: Text(
                  ar ? 'لا توجد إنذارات مقررات' : 'No course warnings',
                ),
              ),
            if (!_loading && !_failed && _more)
              OutlinedButton(
                onPressed: () => _fetch(reset: false),
                child: Text(ar ? 'عرض المزيد' : 'Load more'),
              ),
          ],
        ),
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  final Map<String, dynamic> warning;
  final bool arabic;

  const _WarningCard({required this.warning, required this.arabic});

  @override
  Widget build(BuildContext context) {
    final code = warning['course']?.toString() ?? '';
    final subject = AcademixCoursesCatalog.allCourses
        .where((c) => c.code == code)
        .firstOrNull;
    final date = DateTime.tryParse(
      warning['created_at']?.toString() ?? '',
    )?.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final evidence = warning['evidence'];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subject == null
                  ? code
                  : '${subject.localizedName(arabic)} · $code',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (date != null)
              Text(
                '${localizations.formatMediumDate(date)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}',
              ),
            const SizedBox(height: 8),
            Text(warning['message']?.toString() ?? ''),
            if (evidence is List && evidence.isNotEmpty) ...[
              const Divider(),
              Text(
                arabic
                    ? 'الدرجات وقت إرسال الإنذار'
                    : 'Marks when the warning was sent',
              ),
              for (final item in evidence.whereType<Map>())
                if (item['title'] is String &&
                    item['score'] is num &&
                    item['max_score'] is num)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text(item['title'])),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            "${item['score']} / ${item['max_score']}",
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}
