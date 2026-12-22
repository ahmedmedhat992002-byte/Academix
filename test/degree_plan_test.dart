import 'package:acadmix_app/features/academic_copilot/degree_plan.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Failed courses do not satisfy degree plan groups', () {
    final plan = DegreePlan(
      const AcademicProfileState(
        passedCoursesWithGrades: {
          'HU101': 'F',
          'HU113': 'A',
          'HU112': 'B',
        },
      ),
    );
    expect(plan.earned(plan.passed)[0], 4);
    expect(plan.remaining(plan.passed), 126);
  });

  test('Planning prerequisites unlocks courses without changing the record', () {
    final plan = DegreePlan(const AcademicProfileState());
    expect(plan.unlocks({'BIS201'}), contains('BIS304'));
    expect(plan.unlocks({'MGT101'}), isNot(contains('BIS304')));
    expect(plan.remaining(plan.passed), 130);
  });
}
