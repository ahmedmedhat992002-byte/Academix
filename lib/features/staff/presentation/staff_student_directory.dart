import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/university_database_service.dart';
import 'student_record_screen.dart';

class StaffStudentDirectory extends StatefulWidget {
  const StaffStudentDirectory({super.key});

  @override
  State<StaffStudentDirectory> createState() => _StaffStudentDirectoryState();
}

class _StaffStudentDirectoryState extends State<StaffStudentDirectory> {
  static const pageSize = 30;
  int _page = 0;
  String _filter = '';
  Timer? _debounce;
  late Future<List<Map<String, dynamic>>> _results = _fetch();

  Future<List<Map<String, dynamic>>> _fetch() async {
    if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
      try {
        var query = SupabaseConfig.client!
            .from('student_records')
            .select('owner,id,name,email,level,major,gpa,courses');
        if (_filter.isNotEmpty) {
          final term = _filter
              .replaceAll(r'\', r'\\')
              .replaceAll('%', r'\%')
              .replaceAll('_', r'\_');
          final pattern =
              '"%${term.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}%"';
          query = query.or(
            'name.ilike.$pattern,id.ilike.$pattern,email.ilike.$pattern',
          );
        }
        final list = await query
            .order('name')
            .order('owner')
            .range(_page * pageSize, (_page + 1) * pageSize);
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }

    final all = await UniversityDatabaseService.instance.getAllStudents();
    final filtered = _filter.isEmpty
        ? all
        : all.where((s) {
            final q = _filter.toLowerCase();
            return (s['name']?.toString().toLowerCase().contains(q) ?? false) ||
                (s['id']?.toString().toLowerCase().contains(q) ?? false) ||
                (s['email']?.toString().toLowerCase().contains(q) ?? false) ||
                (s['major']?.toString().toLowerCase().contains(q) ?? false);
          }).toList();
    final start = _page * pageSize;
    if (start >= filtered.length) return [];
    final end = (start + pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  void _load(int page) => setState(() {
    _page = page;
    _results = _fetch();
  });

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              labelText: ar
                  ? 'ابحث بالاسم أو الرقم الجامعي أو البريد'
                  : 'Search by name, student ID or email',
            ),
            onChanged: (value) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 300), () {
                _filter = value.trim();
                _load(0);
              });
            },
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _results,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: TextButton.icon(
                    onPressed: () => _load(_page),
                    icon: const Icon(Icons.refresh),
                    label: Text(
                      ar
                          ? 'تعذّر تحميل الطلاب. أعد المحاولة'
                          : 'Could not load students. Retry',
                    ),
                  ),
                );
              }
              final records = snapshot.data!;
              return Column(
                children: [
                  Expanded(
                    child: records.isEmpty
                        ? Center(
                            child: Text(
                              ar
                                  ? 'لا توجد سجلات طلاب مطابقة'
                                  : 'No matching student records',
                            ),
                          )
                        : ListView.separated(
                            itemCount: records.length.clamp(0, pageSize),
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, i) {
                              final student = records[i];
                              return ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.person_outline),
                                ),
                                title: Text(student['name']),
                                subtitle: Text(
                                  [
                                    student['id'],
                                    student['major'],
                                    student['level'],
                                  ].whereType<String>().join(' • '),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        StudentRecordScreen(student: student),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: ar ? 'السابق' : 'Previous page',
                        onPressed: _page > 0 ? () => _load(_page - 1) : null,
                        icon: const BackButtonIcon(),
                      ),
                      Text(ar ? 'صفحة ${_page + 1}' : 'Page ${_page + 1}'),
                      IconButton(
                        tooltip: ar ? 'التالي' : 'Next page',
                        onPressed: records.length > pageSize
                            ? () => _load(_page + 1)
                            : null,
                        icon: const RotatedBox(
                          quarterTurns: 2,
                          child: BackButtonIcon(),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
