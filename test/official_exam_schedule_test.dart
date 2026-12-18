import 'package:acadmix_app/features/timetable/data/official_exam_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OfficialExamSchedule', () {
    test('contains the official Fall 2026/2027 BA exams', () {
      expect(OfficialExamSchedule.exams.length, 58);
      for (final exam in OfficialExamSchedule.exams) {
        expect(exam.date.isBefore(DateTime(2027, 1, 2)), isFalse);
        expect(exam.date.isAfter(DateTime(2027, 1, 21)), isFalse);
        expect(exam.session, anyOf(1, 3));
      }
    });

    test('matches registered courses ignoring case and Old & New note', () {
      final matched = OfficialExamSchedule.forRegisteredCourses([
        'principles of management',
        'Human Resource Management',
        'Not A Course',
      ]);
      expect(matched.length, 2);
      expect(matched.first.timeRange, '09:00-11:00');
    });
  });
}
