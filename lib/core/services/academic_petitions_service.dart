import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';
import '../models/academic_petition.dart';
import '../repositories/petitions_repository.dart';
import 'notifications_service.dart';

class AcademicPetitionsService {
  AcademicPetitionsService._({
    PetitionsRepository? repository,
    NotificationsService? notifications,
  }) : _repository = repository ?? const SharedPreferencesPetitionsRepository(),
       _notifications = notifications ?? NotificationsService.instance;

  static final AcademicPetitionsService instance = AcademicPetitionsService._();

  /// Test/custom-storage constructor. Production code uses [instance],
  /// which persists on-device only until a server sync is approved.
  factory AcademicPetitionsService.withRepository(
    PetitionsRepository repository, {
    NotificationsService? notifications,
  }) => AcademicPetitionsService._(
    repository: repository,
    notifications: notifications,
  );

  final PetitionsRepository _repository;
  final NotificationsService _notifications;

  static final ValueNotifier<DateTime> petitionsNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  Future<List<AcademicPetition>> getAllPetitions() => _repository.loadAll();

  Future<List<AcademicPetition>> getStudentPetitions(String studentId) async {
    final all = await getAllPetitions();
    if (studentId.isEmpty) return all;
    return all.where((p) => p.studentId == studentId).toList();
  }

  Future<void> _notify(AcademicNotification notification) async {
    try {
      await _notifications.addNotification(notification);
    } catch (error, stack) {
      // The petition itself is already saved; a failed local notification
      // must be visible in logs but must not pretend the petition failed.
      AppLogger.warning('petitions.notification', error, stack);
    }
  }

  Future<void> submitPetition(AcademicPetition petition) async {
    final all = await getAllPetitions();
    all.insert(0, petition);
    await _repository.saveAll(all);

    await _notify(
      AcademicNotification(
        id: 'pet_notif_${DateTime.now().millisecondsSinceEpoch}',
        titleAr: 'تم استلام التماسك بنجاح 📋',
        titleEn: 'Petition Received 📋',
        messageAr:
            'تم تسجيل التماسك الأكاديمي (${petition.typeTitleAr()}) وهو قيد المراجعة لدى المرشد الأكاديمي.',
        messageEn:
            'Your petition (${petition.typeTitleEn()}) has been submitted and is under advisor review.',
        timestamp: DateTime.now(),
        type: NotificationType.approval,
      ),
    );
    petitionsNotifier.value = DateTime.now();
  }

  Future<void> reviewPetition({
    required String petitionId,
    required String status, // 'approved', 'rejected'
    required String feedback,
    required String reviewerRole,
  }) async {
    final all = await getAllPetitions();
    final idx = all.indexWhere((p) => p.id == petitionId);
    if (idx < 0) {
      throw StateError('Petition not found: $petitionId');
    }

    final p = all[idx];
    p.status = status;
    p.advisorFeedback = feedback;
    p.reviewedAt = DateTime.now();
    await _repository.saveAll(all);

    final isApproved = status == 'approved';
    await _notify(
      AcademicNotification(
        id: 'pet_dec_${DateTime.now().millisecondsSinceEpoch}',
        titleAr: isApproved
            ? 'اعتماد وقبول الالتماس الأكاديمي ✅'
            : 'قرار بشأن الالتماس الأكاديمي ⚠️',
        titleEn: isApproved ? 'Petition Approved ✅' : 'Petition Update ⚠️',
        messageAr:
            'قام $reviewerRole بالبت في التماسك (${p.typeTitleAr()} - ${p.courseCode}): ${p.statusTitleAr()}${feedback.isNotEmpty ? "\nملاحظات: $feedback" : ""}',
        messageEn:
            '$reviewerRole reviewed your petition (${p.typeTitleEn()} - ${p.courseCode}): ${p.status.toUpperCase()}${feedback.isNotEmpty ? "\nNote: $feedback" : ""}',
        timestamp: DateTime.now(),
        type: isApproved ? NotificationType.approval : NotificationType.warning,
      ),
    );
    petitionsNotifier.value = DateTime.now();
  }
}
