import 'package:flutter/foundation.dart';

import '../config/supabase_config.dart';
import '../logging/app_logger.dart';
import '../models/academic_petition.dart';
import '../repositories/petitions_repository.dart';
import 'notifications_service.dart';

class AcademicPetitionsService {
  AcademicPetitionsService._({
    PetitionsRepository? repository,
    NotificationsService? notifications,
    bool useRemote = true,
  }) : _repository = repository ?? const SharedPreferencesPetitionsRepository(),
       _notifications = notifications ?? NotificationsService.instance,
       // ignore: prefer_initializing_formals
       _useRemote = useRemote;

  static final AcademicPetitionsService instance = AcademicPetitionsService._();

  /// Test/custom-storage constructor. Production code uses [instance].
  factory AcademicPetitionsService.withRepository(
    PetitionsRepository repository, {
    NotificationsService? notifications,
  }) => AcademicPetitionsService._(
    repository: repository,
    notifications: notifications,
    useRemote: false,
  );

  final PetitionsRepository _repository;
  final NotificationsService _notifications;
  final bool _useRemote;

  static final ValueNotifier<DateTime> petitionsNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  bool get _hasLiveSupabase =>
      _useRemote &&
      !SupabaseConfig.demo &&
      SupabaseConfig.client?.auth.currentUser != null;

  Future<List<AcademicPetition>> getAllPetitions() async {
    if (_hasLiveSupabase) {
      try {
        final rows = await SupabaseConfig.client!
            .from('academic_petitions')
            .select()
            .order('submitted_at', ascending: false);
        final list = rows
            .map((r) => AcademicPetition.fromJson(Map<String, dynamic>.from(r)))
            .toList();
        await _repository.saveAll(list);
        return list;
      } catch (error, stack) {
        AppLogger.warning('petitions.remoteLoad', error, stack);
      }
    }
    return _repository.loadAll();
  }

  Future<List<AcademicPetition>> getStudentPetitions(String studentId) async {
    final all = await getAllPetitions();
    if (_hasLiveSupabase) {
      final uid = SupabaseConfig.client?.auth.currentUser?.id;
      if (uid != null && SupabaseConfig.role == 'Student') {
        return all.where((p) => p.owner == uid || p.studentId == studentId).toList();
      }
    }
    if (studentId.isEmpty) return all;
    return all.where((p) => p.studentId == studentId).toList();
  }

  Future<void> _notify(
    AcademicNotification notification, {
    String? recipientOwner,
    String targetRole = 'all',
  }) async {
    try {
      await _notifications.addNotification(
        notification,
        recipientOwner: recipientOwner,
        targetRole: targetRole,
      );
    } catch (error, stack) {
      AppLogger.warning('petitions.notification', error, stack);
    }
  }

  Future<void> submitPetition(AcademicPetition petition) async {
    if (_hasLiveSupabase) {
      final client = SupabaseConfig.client!;
      final uid = client.auth.currentUser!.id;
      await client.from('academic_petitions').insert({
        'id': petition.id,
        'owner': uid,
        'student_id': petition.studentId,
        'student_name': petition.studentName,
        'type': petition.type.name,
        'course_code': petition.courseCode,
        'reason': petition.reason,
        'status': 'pending',
        'submitted_at': petition.submittedAt.toIso8601String(),
      });
    }

    final all = await _repository.loadAll();
    all.insert(0, petition);
    await _repository.saveAll(all);

    await _notify(
      AcademicNotification(
        id: 'pet_notif_${DateTime.now().millisecondsSinceEpoch}',
        titleAr: 'التماس أكاديمي جديد من طالب 📋',
        titleEn: 'New Student Petition Submitted 📋',
        messageAr:
            'قدّم ${petition.studentName} (${petition.studentId}) التماس (${petition.typeTitleAr()} - ${petition.courseCode}).',
        messageEn:
            '${petition.studentName} (${petition.studentId}) submitted a petition (${petition.typeTitleEn()} - ${petition.courseCode}).',
        timestamp: DateTime.now(),
        type: NotificationType.approval,
      ),
      targetRole: 'staff',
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
    final now = DateTime.now();
    p.status = status;
    p.advisorFeedback = feedback;
    p.reviewerRole = reviewerRole;
    p.reviewedAt = now;

    if (_hasLiveSupabase) {
      await SupabaseConfig.client!
          .from('academic_petitions')
          .update({
            'status': status,
            'advisor_feedback': feedback,
            'reviewer_role': reviewerRole,
            'reviewed_at': now.toIso8601String(),
          })
          .eq('id', petitionId);
    }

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
      recipientOwner: p.owner,
    );
    petitionsNotifier.value = DateTime.now();
  }
}
