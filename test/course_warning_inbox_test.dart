import 'package:acadmix_app/features/dashboard/presentation/widgets/course_warning_inbox.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Displays message, assessment snapshot, and actual recorded date',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CourseWarningInbox(
            arabic: false,
            loadPage: (offset, count) async => [
              {
                'id': 'test-warning',
                'course': 'MIS101',
                'message': 'Please arrange an advising session.',
                'created_at': '2026-05-14T12:00:00',
                'evidence': [
                  {'id': 'q1', 'title': 'Quiz 1', 'score': 2, 'max_score': 10},
                  {'id': 'm1', 'title': 'Midterm', 'score': 9, 'max_score': 30},
                ],
              },
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Please arrange an advising session.'), findsOneWidget);
      expect(find.text('Quiz 1'), findsOneWidget);
      expect(find.text('2 / 10'), findsOneWidget);
      expect(find.text('Midterm'), findsOneWidget);
      expect(find.text('9 / 30'), findsOneWidget);
      expect(find.textContaining('May 14'), findsOneWidget);
    },
  );
  testWidgets(
    'A failed inbox is retryable and empty data is not presented as an error',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: CourseWarningInbox(
            arabic: false,
            loadPage: (offset, count) async {
              calls++;
              if (calls == 1) throw StateError('No network');
              return [];
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No course warnings'), findsNothing);
      expect(find.text('Could not load course warnings'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('No course warnings'), findsOneWidget);
      expect(calls, 2);
    },
  );
}
