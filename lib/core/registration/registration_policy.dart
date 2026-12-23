/// Local enforcement of the approved Academix registration rules.
///
/// This is deliberately pure Dart so the same decisions can be unit-tested
/// and later mirrored by server-side policies. Hiding controls in the UI is
/// not a security boundary; Supabase RLS/RPC enforcement is still required.
enum RegistrationActorRole { student, adviser, admin }

enum RegistrationStatus {
  draft,
  pendingAdviser,
  revisionRequested,
  rejected,
  approved,
  adminRegistered,
}

abstract final class RegistrationPolicy {
  /// New-regulation graduation total confirmed by Ahmed on 2026-12-18.
  static const int graduationCreditHours = 130;

  static int yearLevelFromText(Object? value) {
    final text = value?.toString().toLowerCase() ?? '';
    if (text.contains('1') || text.contains('freshman')) return 1;
    if (text.contains('2') || text.contains('sophomore')) return 2;
    if (text.contains('3') || text.contains('junior')) return 3;
    if (text.contains('4') || text.contains('senior')) return 4;
    return 1;
  }

  static RegistrationActorRole roleFromText(Object? value) {
    return switch (value?.toString().trim().toLowerCase()) {
      'admin' => RegistrationActorRole.admin,
      'adviser' || 'advisor' => RegistrationActorRole.adviser,
      _ => RegistrationActorRole.student,
    };
  }

  static RegistrationStatus statusFromText(Object? value) {
    final text = value?.toString().trim().toLowerCase() ?? '';
    if (text.contains('admin_registered') ||
        text.contains('admin registered')) {
      return RegistrationStatus.adminRegistered;
    }
    if (text.contains('reject')) return RegistrationStatus.rejected;
    if (text.contains('revision')) {
      return RegistrationStatus.revisionRequested;
    }
    if (text.contains('approved')) return RegistrationStatus.approved;
    if (text.contains('pending')) return RegistrationStatus.pendingAdviser;
    return RegistrationStatus.draft;
  }

  static String statusValue(RegistrationStatus status) => switch (status) {
    RegistrationStatus.draft => 'draft',
    RegistrationStatus.pendingAdviser => 'pending_adviser',
    RegistrationStatus.revisionRequested => 'revision_requested',
    RegistrationStatus.rejected => 'rejected',
    RegistrationStatus.approved => 'approved',
    RegistrationStatus.adminRegistered => 'admin_registered',
  };

  static bool isEnrolled(RegistrationStatus status) =>
      status == RegistrationStatus.approved ||
      status == RegistrationStatus.adminRegistered;

  static bool isPending(RegistrationStatus status) =>
      status == RegistrationStatus.pendingAdviser;

  static bool isRejected(RegistrationStatus status) =>
      status == RegistrationStatus.rejected ||
      status == RegistrationStatus.revisionRequested;

  static bool isLocked(RegistrationStatus status) => isEnrolled(status);

  static bool canEditCourses({
    required RegistrationActorRole actor,
    required int studentYear,
    required RegistrationStatus status,
  }) {
    if (studentYear <= 1) {
      // First-year registration belongs exclusively to the Advisor and is
      // approved immediately upon registration.
      return actor == RegistrationActorRole.adviser;
    }
    // From year two the student owns the selection until approved by Advisor
    // (including editing/cancelling a pending registration before decision).
    return actor == RegistrationActorRole.student &&
        (status == RegistrationStatus.draft ||
            status == RegistrationStatus.pendingAdviser ||
            status == RegistrationStatus.revisionRequested ||
            status == RegistrationStatus.rejected);
  }

  static bool canSubmit({
    required RegistrationActorRole actor,
    required int studentYear,
    required RegistrationStatus status,
  }) => canEditCourses(actor: actor, studentYear: studentYear, status: status);

  static bool canAdviserRegisterFirstYear({
    required RegistrationActorRole actor,
    required int studentYear,
  }) => actor == RegistrationActorRole.adviser && studentYear <= 1;

  static bool canAdviserReview({
    required int studentYear,
    required RegistrationStatus status,
  }) => studentYear >= 2 && status == RegistrationStatus.pendingAdviser;

  static void validateAdviserDecision({
    required int studentYear,
    required RegistrationStatus status,
    required bool approve,
    String? revisionReason,
  }) {
    if (!canAdviserReview(studentYear: studentYear, status: status)) {
      throw StateError(
        studentYear <= 1
            ? 'First-year registration is handled directly by the Advisor.'
            : 'Only a pending registration can be reviewed by Advisor.',
      );
    }
  }

  static void validateAdminOverride({
    required RegistrationStatus status,
    required String reason,
  }) {
    if (status != RegistrationStatus.approved &&
        status != RegistrationStatus.adminRegistered) {
      throw StateError('Admin override is only for a locked registration.');
    }
    if (reason.trim().isEmpty) {
      throw const FormatException(
        'A documented reason is required for an Admin override.',
      );
    }
  }
}
