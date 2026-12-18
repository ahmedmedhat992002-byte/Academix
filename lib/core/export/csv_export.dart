/// CSV report generation (students, audit trail, catalog).
///
/// Output starts with a UTF-8 BOM so Excel renders Arabic correctly.
/// Saving/sharing the generated text is left to the UI layer.
abstract final class CsvExport {
  static String escapeCell(Object? value) {
    final text = value?.toString() ?? '';
    if (text.contains(',') ||
        text.contains('"') ||
        text.contains('\n') ||
        text.contains('\r')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  static String build(List<String> headers, List<List<Object?>> rows) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(headers.map(escapeCell).join(','));
    for (final row in rows) {
      buffer.writeln(row.map(escapeCell).join(','));
    }
    return buffer.toString();
  }

  static String studentsReport(List<Map<String, dynamic>> students) {
    return build(
      const [
        'student_id',
        'name',
        'email',
        'major',
        'level',
        'gpa',
        'registration_status',
        'adviser',
        'courses',
        'attendance',
      ],
      students.map((s) {
        final courses = s['courses'] is List
            ? (s['courses'] as List).join(' ')
            : (s['courses']?.toString() ?? '');
        return [
          s['id'],
          s['name'],
          s['email'],
          s['major'],
          s['level'],
          s['gpa'],
          s['status'] ?? s['registrationStatus'],
          s['advisor'] ?? s['academicAdvisor'],
          courses,
          s['attendance'],
        ];
      }).toList(),
    );
  }

  static String auditReport(List<Map<String, dynamic>> events) {
    return build(
      const [
        'occurred_at',
        'kind',
        'actor_role',
        'student_id',
        'previous_status',
        'new_status',
        'courses',
        'reason',
        'details',
      ],
      events.map((e) {
        final courses = e['courses'] is List
            ? (e['courses'] as List).join(' ')
            : (e['courses']?.toString() ?? '');
        return [
          e['occurred_at'],
          e['kind'],
          e['actor_role'],
          e['student_id'],
          e['previous_status'],
          e['new_status'],
          courses,
          e['reason'],
          e['details'],
        ];
      }).toList(),
    );
  }
}
