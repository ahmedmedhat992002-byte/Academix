import '../models/timetable_slot.dart';

/// Result of parsing a CSV file before anything is saved.
///
/// The UI shows [errors] to the user and only persists [rows] after an
/// explicit confirmation, so a malformed file can never half-import.
class CsvImportPreview<T> {
  const CsvImportPreview({required this.rows, required this.errors});

  final List<T> rows;
  final List<String> errors;

  bool get hasErrors => errors.isNotEmpty;
  bool get canImport => rows.isNotEmpty && errors.isEmpty;
}

class AttendanceImportRow {
  const AttendanceImportRow({
    required this.studentId,
    required this.courseCode,
    required this.held,
    required this.attended,
    this.warningAtAbsences,
  });

  final String studentId;
  final String courseCode;
  final int held;
  final int attended;
  final int? warningAtAbsences;

  Map<String, dynamic> toJson() => {
    'owner': studentId,
    'course': courseCode,
    'held': held,
    'attended': attended,
    if (warningAtAbsences != null) 'warning_at_absences': warningAtAbsences,
  };
}

class _CsvRecord {
  const _CsvRecord(this.line, this.cells);
  final int line;
  final List<String> cells;
}

/// Minimal RFC-4180-style CSV reader with delimiter detection.
///
/// Supports comma, semicolon and tab delimiters (Excel exports in Arabic
/// locales commonly use semicolons), quoted cells, escaped quotes and
/// newlines inside quoted cells. No external package is required.
abstract final class CsvImport {
  static List<_CsvRecord> _parse(String source) {
    final text = source.replaceFirst('\uFEFF', '');
    if (text.trim().isEmpty) return const [];
    final delimiter = _detectDelimiter(text);
    final records = <_CsvRecord>[];
    var cells = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;
    var line = 1;
    var recordLine = 1;

    void endCell() {
      cells.add(cell.toString().trim());
      cell.clear();
    }

    void endRecord() {
      endCell();
      if (cells.any((c) => c.isNotEmpty)) {
        records.add(_CsvRecord(recordLine, List.of(cells)));
      }
      cells = <String>[];
    }

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          if (ch == '\n') line++;
          cell.write(ch);
        }
        continue;
      }
      if (ch == '"' && cell.isEmpty) {
        inQuotes = true;
      } else if (ch == delimiter) {
        endCell();
      } else if (ch == '\r') {
        // Handled together with the following \n, or alone below.
        if (i + 1 >= text.length || text[i + 1] != '\n') {
          endRecord();
          line++;
          recordLine = line;
        }
      } else if (ch == '\n') {
        endRecord();
        line++;
        recordLine = line;
      } else {
        cell.write(ch);
      }
    }
    if (cell.isNotEmpty || cells.isNotEmpty) endRecord();
    return records;
  }

  static String _detectDelimiter(String text) {
    final firstLine = text
        .split(RegExp(r'\r?\n'))
        .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
    var best = ',';
    var bestCount = -1;
    for (final candidate in [',', ';', '\t']) {
      var count = 0;
      var inQuotes = false;
      for (var i = 0; i < firstLine.length; i++) {
        final ch = firstLine[i];
        if (ch == '"') inQuotes = !inQuotes;
        if (!inQuotes && ch == candidate) count++;
      }
      if (count > bestCount) {
        best = candidate;
        bestCount = count;
      }
    }
    return best;
  }

  static String _normaliseHeader(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\s\-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');

  static Map<String, int> _headerIndex(
    _CsvRecord header,
    Map<String, List<String>> aliases,
    List<String> errors,
  ) {
    final normalised = header.cells.map(_normaliseHeader).toList();
    final index = <String, int>{};
    for (final entry in aliases.entries) {
      final names = entry.value.map(_normaliseHeader).toSet();
      final found = normalised.indexWhere(names.contains);
      if (found >= 0) index[entry.key] = found;
    }
    return index;
  }

  static String _cell(_CsvRecord record, Map<String, int> index, String key) {
    final i = index[key];
    if (i == null || i >= record.cells.length) return '';
    return record.cells[i].trim();
  }

  static bool _requireHeaders(
    Map<String, int> index,
    List<String> required,
    List<String> errors,
  ) {
    final missing = required.where((k) => !index.containsKey(k)).toList();
    if (missing.isEmpty) return true;
    errors.add(
      'Row 1: missing required column(s): ${missing.join(', ')}. '
      'Expected a header row; no rows were imported.',
    );
    return false;
  }

  /// Attendance CSV columns:
  /// `student_id,course_code,held,attended[,warning_at_absences]`
  /// Arabic header aliases are accepted for every column.
  static CsvImportPreview<AttendanceImportRow> parseAttendance(String source) {
    final records = _parse(source);
    final errors = <String>[];
    if (records.isEmpty) {
      return const CsvImportPreview(
        rows: [],
        errors: ['The file is empty; no rows were imported.'],
      );
    }
    final index = _headerIndex(records.first, {
      'student_id': [
        'student_id',
        'student',
        'owner',
        'id',
        'الرقم الجامعي',
        'رقم الطالب',
        'الطالب',
      ],
      'course_code': [
        'course_code',
        'course',
        'code',
        'كود المقرر',
        'المقرر',
        'المادة',
      ],
      'held': [
        'held',
        'sessions_held',
        'total',
        'المحاضرات المنعقدة',
        'المنعقدة',
        'إجمالي المحاضرات',
        'المحاضرات',
      ],
      'attended': ['attended', 'present', 'الحضور', 'حضر', 'محاضرات الحضور'],
      'warning_at_absences': [
        'warning_at_absences',
        'warning_limit',
        'حد الإنذار',
        'إنذار الغياب',
      ],
    }, errors);
    if (!_requireHeaders(index, [
      'student_id',
      'course_code',
      'held',
      'attended',
    ], errors)) {
      return CsvImportPreview(rows: const [], errors: errors);
    }

    final rows = <AttendanceImportRow>[];
    final seen = <String>{};
    for (final record in records.skip(1)) {
      final studentId = _cell(record, index, 'student_id');
      final courseCode = _cell(
        record,
        index,
        'course_code',
      ).toUpperCase().replaceAll(' ', '');
      final held = int.tryParse(_cell(record, index, 'held'));
      final attended = int.tryParse(_cell(record, index, 'attended'));
      final warningRaw = _cell(record, index, 'warning_at_absences');
      final warning = warningRaw.isEmpty ? null : int.tryParse(warningRaw);

      if (studentId.isEmpty || courseCode.isEmpty) {
        errors.add(
          'Row ${record.line}: student_id and course_code are required.',
        );
        continue;
      }
      if (held == null || attended == null || held < 0 || attended < 0) {
        errors.add(
          'Row ${record.line}: held and attended must be non-negative whole numbers.',
        );
        continue;
      }
      if (attended > held) {
        errors.add(
          'Row ${record.line}: attended ($attended) cannot exceed held ($held).',
        );
        continue;
      }
      if (warningRaw.isNotEmpty && (warning == null || warning < 0)) {
        errors.add(
          'Row ${record.line}: warning_at_absences must be a non-negative whole number.',
        );
        continue;
      }
      final key = '$studentId|$courseCode';
      if (!seen.add(key)) {
        errors.add(
          'Row ${record.line}: duplicate attendance row for $studentId / $courseCode.',
        );
        continue;
      }
      rows.add(
        AttendanceImportRow(
          studentId: studentId,
          courseCode: courseCode,
          held: held,
          attended: attended,
          warningAtAbsences: warning,
        ),
      );
    }
    if (rows.isEmpty && errors.isEmpty) {
      errors.add('No data rows found under the header; nothing to import.');
    }
    return CsvImportPreview(rows: rows, errors: errors);
  }

  static const _dayNames = <String, int>{
    'sunday': 0,
    'sun': 0,
    'الأحد': 0,
    'الاحد': 0,
    '0': 0,
    'monday': 1,
    'mon': 1,
    'الإثنين': 1,
    'الاثنين': 1,
    '1': 1,
    'tuesday': 2,
    'tue': 2,
    'الثلاثاء': 2,
    '2': 2,
    'wednesday': 3,
    'wed': 3,
    'الأربعاء': 3,
    'الاربعاء': 3,
    '3': 3,
    'thursday': 4,
    'thu': 4,
    'الخميس': 4,
    '4': 4,
  };

  static const _daysAr = ['الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس'];
  static const _daysEn = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
  ];

  static int? _minutes(String value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (h > 23 || m > 59) return null;
    return h * 60 + m;
  }

  static bool _truthy(String value) => const {
    'true',
    'yes',
    'y',
    '1',
    'نعم',
    'أونلاين',
    'اونلاين',
    'online',
  }.contains(value.trim().toLowerCase());

  /// Timetable CSV columns:
  /// `course_code,day,start,end[,type,online,hall_or_link,instructor,semester,section,academic_year]`
  /// `day` accepts Sunday..Thursday, الأحد..الخميس, or 0..4.
  /// `type` accepts lecture/lab (محاضرة/سكشن). Times are 24h HH:mm.
  static CsvImportPreview<TimetableSlot> parseTimetable(
    String source, {
    required String defaultSemester,
  }) {
    final records = _parse(source);
    final errors = <String>[];
    if (records.isEmpty) {
      return const CsvImportPreview(
        rows: [],
        errors: ['The file is empty; no rows were imported.'],
      );
    }
    final index = _headerIndex(records.first, {
      'course_code': [
        'course_code',
        'course',
        'code',
        'كود المقرر',
        'المقرر',
        'المادة',
      ],
      'day': ['day', 'day_index', 'weekday', 'اليوم'],
      'start': ['start', 'start_time', 'from', 'البداية', 'من'],
      'end': ['end', 'end_time', 'to', 'النهاية', 'إلى', 'الى'],
      'type': ['type', 'session_type', 'is_lab', 'النوع'],
      'online': ['online', 'is_online', 'أونلاين', 'اونلاين'],
      'hall_or_link': [
        'hall_or_link',
        'hall',
        'room',
        'link',
        'القاعة',
        'المدرج',
        'الرابط',
      ],
      'instructor': ['instructor', 'lecturer', 'المحاضر', 'الأستاذ', 'الدكتور'],
      'semester': ['semester', 'term', 'الفصل', 'الترم'],
      'section': ['section', 'الشعبة', 'السكشن'],
      'academic_year': ['academic_year', 'level', 'الفرقة', 'المستوى'],
    }, errors);
    if (!_requireHeaders(index, [
      'course_code',
      'day',
      'start',
      'end',
    ], errors)) {
      return CsvImportPreview(rows: const [], errors: errors);
    }

    final rows = <TimetableSlot>[];
    final seen = <String>{};
    for (final record in records.skip(1)) {
      final courseCode = _cell(
        record,
        index,
        'course_code',
      ).toUpperCase().replaceAll(' ', '');
      final dayRaw = _cell(record, index, 'day').toLowerCase();
      final day = _dayNames[dayRaw];
      final start = _cell(record, index, 'start');
      final end = _cell(record, index, 'end');
      final startMinutes = _minutes(start);
      final endMinutes = _minutes(end);
      final typeRaw = _cell(record, index, 'type').toLowerCase();
      final isLab =
          typeRaw.contains('lab') ||
          typeRaw.contains('section') ||
          typeRaw.contains('سكشن') ||
          typeRaw.contains('معمل') ||
          _truthy(typeRaw) && index.containsKey('type') && typeRaw == 'true';

      if (courseCode.isEmpty) {
        errors.add('Row ${record.line}: course_code is required.');
        continue;
      }
      if (day == null) {
        errors.add(
          'Row ${record.line}: unknown day "$dayRaw" (use Sunday-Thursday, الأحد-الخميس, or 0-4).',
        );
        continue;
      }
      if (startMinutes == null || endMinutes == null) {
        errors.add(
          'Row ${record.line}: start and end must be 24h times like 09:00 and 11:00.',
        );
        continue;
      }
      if (endMinutes <= startMinutes) {
        errors.add('Row ${record.line}: end time must be after start time.');
        continue;
      }
      final section = _cell(record, index, 'section');
      final key =
          '$courseCode|$day|$start|$end|${isLab ? 'lab' : 'lec'}|$section';
      if (!seen.add(key)) {
        errors.add(
          'Row ${record.line}: duplicate timetable row for $courseCode on ${_daysEn[day]} $start.',
        );
        continue;
      }
      final semester = _cell(record, index, 'semester');
      final academicYear = _cell(record, index, 'academic_year');
      rows.add(
        TimetableSlot(
          courseCode: courseCode,
          dayNameAr: _daysAr[day],
          dayNameEn: _daysEn[day],
          dayIndex: day,
          startTime: start.padLeft(5, '0'),
          endTime: end.padLeft(5, '0'),
          isOnline: _truthy(_cell(record, index, 'online')),
          hallOrLink: _cell(record, index, 'hall_or_link'),
          instructor: _cell(record, index, 'instructor'),
          isLab: isLab,
          semester: semester.isEmpty ? defaultSemester : semester,
          academicYear: academicYear.isEmpty ? 'All Levels' : academicYear,
          section: section.isEmpty ? null : section,
        ),
      );
    }
    if (rows.isEmpty && errors.isEmpty) {
      errors.add('No data rows found under the header; nothing to import.');
    }
    return CsvImportPreview(rows: rows, errors: errors);
  }
}
