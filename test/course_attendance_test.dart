import 'package:acadmix_app/shared/widgets/course_attendance_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Attendance shows the supplied threshold and handles missing policy',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CourseAttendanceList(
              ar: false,
              rows: [
                {
                  'course': 'MIS101',
                  'held': 10,
                  'attended': 8,
                  'warning_at_absences': 3,
                },
                {
                  'course': 'HUM101',
                  'held': 10,
                  'attended': 7,
                  'warning_at_absences': 3,
                },
                {
                  'course': 'HUM102',
                  'held': 8,
                  'attended': 4,
                  'warning_at_absences': null,
                },
              ],
            ),
          ),
        ),
      );
      expect(find.text('Warning after 1 more absence'), findsOneWidget);
      expect(find.text('Absence warning threshold reached'), findsOneWidget);
      expect(find.text('Attended 4 of 8 sessions'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber), findsNWidgets(2));
    },
  );
}
