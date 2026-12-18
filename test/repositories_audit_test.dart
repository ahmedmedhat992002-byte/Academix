import 'package:acadmix_app/core/audit/audit_log_service.dart';
import 'package:acadmix_app/core/models/academic_petition.dart';
import 'package:acadmix_app/core/repositories/notifications_repository.dart';
import 'package:acadmix_app/core/repositories/petitions_repository.dart';
import 'package:acadmix_app/core/services/academic_petitions_service.dart';
import 'package:acadmix_app/core/services/notifications_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePetitionsRepository implements PetitionsRepository {
  List<AcademicPetition> stored = [];

  @override
  Future<List<AcademicPetition>> loadAll() async => List.of(stored);

  @override
  Future<void> saveAll(List<AcademicPetition> petitions) async {
    stored = List.of(petitions);
  }
}

class _FakeNotificationsRepository implements NotificationsRepository {
  List<AcademicNotification> stored = [];

  @override
  Future<List<AcademicNotification>> loadAll() async => List.of(stored);

  @override
  Future<void> saveAll(List<AcademicNotification> notifications) async {
    stored = List.of(notifications);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('repository-backed services', () {
    test('petitions save and review through the repository', () async {
      final repository = _FakePetitionsRepository();
      final notifications = NotificationsService.withRepository(
        _FakeNotificationsRepository(),
      );
      final service = AcademicPetitionsService.withRepository(
        repository,
        notifications: notifications,
      );
      final petition = AcademicPetition(
        id: 'p1',
        studentId: 'S1',
        studentName: 'Student',
        type: PetitionType.general,
        courseCode: 'MIS101',
        reason: 'Please add MIS101',
        submittedAt: DateTime(2026, 12, 18),
      );
      await service.submitPetition(petition);
      expect(repository.stored, hasLength(1));

      await service.reviewPetition(
        petitionId: 'p1',
        status: 'approved',
        feedback: 'OK',
        reviewerRole: 'Advisor',
      );
      expect(repository.stored.single.status, 'approved');
      expect(repository.stored.single.advisorFeedback, 'OK');

      expect(
        () => service.reviewPetition(
          petitionId: 'missing',
          status: 'approved',
          feedback: '',
          reviewerRole: 'Advisor',
        ),
        throwsStateError,
      );
    });

    test('notifications save, count unread and mark read', () async {
      final repository = _FakeNotificationsRepository();
      final service = NotificationsService.withRepository(repository);
      await service.addNotification(
        AcademicNotification(
          id: 'n1',
          titleAr: 'عنوان',
          titleEn: 'Title',
          messageAr: 'رسالة',
          messageEn: 'Message',
          timestamp: DateTime(2026, 12, 18),
          type: NotificationType.general,
        ),
      );
      expect(repository.stored, hasLength(1));
      expect(await service.getUnreadCount(), 1);
      await service.markAllAsRead();
      expect(await service.getUnreadCount(), 0);
    });

    test('corrupt stored petitions fail loudly instead of vanishing', () async {
      SharedPreferences.setMockInitialValues({
        'academic_petitions_db': '{not json',
      });
      const repository = SharedPreferencesPetitionsRepository();
      expect(repository.loadAll(), throwsA(isA<FormatException>()));
    });
  });

  group('local audit log', () {
    test('append adds a timestamp and preserves existing events', () async {
      SharedPreferences.setMockInitialValues({});
      final audit = AuditLogService.instance;
      await audit.append({
        'kind': 'adviser_approve_registration',
        'actor_role': 'adviser',
        'student_id': 'S1',
      });
      await audit.append({
        'kind': 'admin_override_registration',
        'actor_role': 'admin',
        'student_id': 'S1',
        'reason': 'Documented',
      });
      final events = await audit.readAll();
      expect(events, hasLength(2));
      expect(events.first['occurred_at'], isNotNull);
      expect(events.last['reason'], 'Documented');
    });
  });
}
