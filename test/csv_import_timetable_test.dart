import 'package:acadmix_app/core/import/csv_import.dart';
import 'package:acadmix_app/core/models/timetable_slot.dart';
import 'package:acadmix_app/core/timetable/timetable_conflicts.dart';
import 'package:flutter_test/flutter_test.dart';

TimetableSlot slot(String code, int day, String start, String end) {
  const daysAr = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس'];
  const daysEn = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday'];
  return TimetableSlot(
    id: '$code-$day-$start',
    courseCode: code,
    dayNameAr: daysAr[day],
    dayNameEn: daysEn[day],
    dayIndex: day,
    startTime: start,
    endTime: end,
    isOnline: false,
    hallOrLink: 'Hall 1',
    instructor: 'Dr A',
  );
}

void main() {
  group('attendance CSV import preview', () {
    test('parses valid rows, quoted cells and Arabic headers', () {
      final preview = CsvImport.parseAttendance(
        'الرقم الجامعي,كود المقرر,المحاضرات,الحضور\n'
        '"2024,001",MIS101,10,9\n'
        '2024002,HUM101,12,12\n',
      );
      expect(preview.errors, isEmpty);
      expect(preview.canImport, isTrue);
      expect(preview.rows, hasLength(2));
      expect(preview.rows.first.studentId, '2024,001');
      expect(preview.rows.first.attended, 9);
    });

    test('semicolon delimiter and BOM are accepted', () {
      final preview = CsvImport.parseAttendance(
        '\uFEFFstudent_id;course_code;held;attended\nS1;MIS101;10;8\n',
      );
      expect(preview.errors, isEmpty);
      expect(preview.rows.single.attended, 8);
    });

    test('invalid and duplicate rows block the import with row errors', () {
      final preview = CsvImport.parseAttendance(
        'student_id,course_code,held,attended\n'
        'S1,MIS101,10,11\n'
        'S1,MIS101,10,9\n'
        'S1,MIS101,10,8\n'
        'S2,HUM101,-1,0\n',
      );
      expect(preview.canImport, isFalse);
      expect(preview.errors.length, greaterThanOrEqualTo(3));
      expect(preview.errors.first, contains('Row 2'));
    });

    test('missing required columns are reported before saving', () {
      final preview = CsvImport.parseAttendance('student,course\nS1,MIS101\n');
      expect(preview.canImport, isFalse);
      expect(preview.errors.single, contains('missing required column'));
    });
  });

  group('timetable CSV import preview', () {
    test('parses English and Arabic days, labs and online slots', () {
      final preview = CsvImport.parseTimetable(
        'course_code,day,start,end,type,online,hall_or_link,instructor\n'
        'MIS101,Sunday,09:00,11:00,lecture,false,Hall 1,Dr A\n'
        'MIS101,الاثنين,11:00,12:00,سكشن,true,https://example.invalid,Dr B\n',
        defaultSemester: 'Fall',
      );
      expect(preview.errors, isEmpty);
      expect(preview.rows, hasLength(2));
      expect(preview.rows.last.dayIndex, 1);
      expect(preview.rows.last.isLab, isTrue);
      expect(preview.rows.last.isOnline, isTrue);
    });

    test('bad day, bad time, reversed time and duplicates are errors', () {
      final preview = CsvImport.parseTimetable(
        'course_code,day,start,end\n'
        'MIS101,Friday,09:00,11:00\n'
        'HUM101,Monday,25:00,26:00\n'
        'HUM102,Tuesday,12:00,11:00\n'
        'MIS101,Sunday,09:00,11:00\n'
        'MIS101,Sunday,09:00,11:00\n',
        defaultSemester: 'Fall',
      );
      expect(preview.canImport, isFalse);
      expect(preview.errors.length, greaterThanOrEqualTo(4));
    });
  });

  group('timetable conflicts and registered-course linking', () {
    test('overlaps conflict; back-to-back sessions do not', () {
      final conflicts = TimetableConflicts.find([
        slot('MIS101', 0, '09:00', '11:00'),
        slot('HUM101', 0, '10:00', '12:00'),
        slot('HUM102', 0, '12:00', '13:00'),
        slot('BUS101', 1, '10:00', '12:00'),
      ]);
      expect(conflicts, hasLength(1));
      expect(conflicts.single.first.courseCode, 'MIS101');
      expect(conflicts.single.second.courseCode, 'HUM101');
    });

    test('only published slots for registered courses are returned', () {
      final published = [
        slot('MIS101', 0, '09:00', '11:00'),
        slot('OTH999', 0, '09:00', '11:00'),
      ];
      final mine = TimetableConflicts.forRegisteredCourses([
        'MIS101',
        'HUM101',
      ], published);
      expect(mine.map((s) => s.courseCode), ['MIS101']);
      expect(
        TimetableConflicts.missingCourses(['MIS101', 'HUM101'], published),
        ['HUM101'],
      );
    });
  });
}
