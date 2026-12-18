import 'package:acadmix_app/core/registration/registration_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('approved registration policy', () {
    test('graduation total is 130 credit hours', () {
      expect(RegistrationPolicy.graduationCreditHours, 130);
    });

    test('first-year student cannot self-register; Admin can', () {
      expect(
        RegistrationPolicy.canEditCourses(
          actor: RegistrationActorRole.student,
          studentYear: 1,
          status: RegistrationStatus.draft,
        ),
        isFalse,
      );
      expect(
        RegistrationPolicy.canEditCourses(
          actor: RegistrationActorRole.admin,
          studentYear: 1,
          status: RegistrationStatus.draft,
        ),
        isTrue,
      );
      expect(
        RegistrationPolicy.canAdviserReview(
          studentYear: 1,
          status: RegistrationStatus.pendingAdviser,
        ),
        isFalse,
      );
    });

    test('year-two student edits; adviser reviews but never edits', () {
      expect(
        RegistrationPolicy.canEditCourses(
          actor: RegistrationActorRole.student,
          studentYear: 2,
          status: RegistrationStatus.revisionRequested,
        ),
        isTrue,
      );
      expect(
        RegistrationPolicy.canEditCourses(
          actor: RegistrationActorRole.adviser,
          studentYear: 2,
          status: RegistrationStatus.pendingAdviser,
        ),
        isFalse,
      );
      expect(
        RegistrationPolicy.canAdviserReview(
          studentYear: 2,
          status: RegistrationStatus.pendingAdviser,
        ),
        isTrue,
      );
    });

    test('revision and admin override require reasons; approved is locked', () {
      expect(
        () => RegistrationPolicy.validateAdviserDecision(
          studentYear: 3,
          status: RegistrationStatus.pendingAdviser,
          approve: false,
          revisionReason: ' ',
        ),
        throwsFormatException,
      );
      expect(
        RegistrationPolicy.canEditCourses(
          actor: RegistrationActorRole.student,
          studentYear: 3,
          status: RegistrationStatus.approved,
        ),
        isFalse,
      );
      expect(
        () => RegistrationPolicy.validateAdminOverride(
          status: RegistrationStatus.approved,
          reason: '',
        ),
        throwsFormatException,
      );
    });

  });
}
