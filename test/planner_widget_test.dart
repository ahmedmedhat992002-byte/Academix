import 'package:acadmix_app/features/academic_copilot/presentation/widgets/graduation_planner.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Editing plan B updates its credit projection independently', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GraduationPlanner(profile: AcademicProfileState()),
      ),
    );
    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Edit B'),
      400,
      scrollable: scroll,
    );
    await tester.tap(find.text('Edit B'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'MGT101');
    await tester.pumpAndSettle();
    final course = find.byType(CheckboxListTile);
    await tester.ensureVisible(course);
    await tester.tap(course);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit B'));
    expect(find.text('Plan B  ·  3 eligible credits'), findsOneWidget);
    expect(find.text('Plan A  ·  0 eligible credits'), findsOneWidget);
  });
}
