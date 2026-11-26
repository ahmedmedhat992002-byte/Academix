import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/academic_petition.dart';
import 'notifications_service.dart';

class AcademicPetitionsService {
  static const String _kPetitionsKey = 'academic_petitions_db';

  AcademicPetitionsService._();
  static final AcademicPetitionsService instance = AcademicPetitionsService._();

  static final ValueNotifier<DateTime> petitionsNotifier =
      ValueNotifier<DateTime>(DateTime.now());

  Future<List<AcademicPetition>> getAllPetitions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kPetitionsKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> list = jsonDecode(raw);
        return list
            .map((e) => AcademicPetition.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<AcademicPetition>> getStudentPetitions(String studentId) async {
    final all = await getAllPetitions();
    if (studentId.isEmpty) return all;
    return all.where((p) => p.studentId == studentId).toList();
  }

  Future<void> submitPetition(AcademicPetition petition) async {
    final all = await getAllPetitions();
    all.insert(0, petition);

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(all.map((p) => p.toJson()).toList());
      await prefs.setString(_kPetitionsKey, raw);
    } catch (_) {}

    try {
      await NotificationsService.instance.addNotification(
        AcademicNotification(
          id: 'pet_notif_${DateTime.now().millisecondsSinceEpoch}',
          titleAr: 'تم استلام التماسك بنجاح 📋',
          titleEn: 'Petition Received 📋',
          messageAr: 'تم تسجيل التماسك الأكاديمي (${petition.typeTitleAr()}) وهو قيد المراجعة لدى المرشد الأكاديمي.',
          messageEn: 'Your petition (${petition.typeTitleEn()}) has been submitted and is under advisor review.',
          timestamp: DateTime.now(),
          type: NotificationType.approval,
        ),
      );
    } catch (_) {}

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
    if (idx < 0) return;

    final p = all[idx];
    p.status = status;
    p.advisorFeedback = feedback;
    p.reviewedAt = DateTime.now();

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(all.map((e) => e.toJson()).toList());
      await prefs.setString(_kPetitionsKey, raw);
    } catch (_) {}

    final isApproved = status == 'approved';
    try {
      await NotificationsService.instance.addNotification(
        AcademicNotification(
          id: 'pet_dec_${DateTime.now().millisecondsSinceEpoch}',
          titleAr: isApproved ? 'اعتماد وقبول الالتماس الأكاديمي ✅' : 'قرار بشأن الالتماس الأكاديمي ⚠️',
          titleEn: isApproved ? 'Petition Approved ✅' : 'Petition Update ⚠️',
          messageAr: 'قام $reviewerRole بالبت في التماسك (${p.typeTitleAr()} - ${p.courseCode}): ${p.statusTitleAr()}${feedback.isNotEmpty ? "\nملاحظات: $feedback" : ""}',
          messageEn: '$reviewerRole reviewed your petition (${p.typeTitleEn()} - ${p.courseCode}): ${p.status.toUpperCase()}${feedback.isNotEmpty ? "\nNote: $feedback" : ""}',
          timestamp: DateTime.now(),
          type: isApproved ? NotificationType.approval : NotificationType.warning,
        ),
      );
    } catch (_) {}

    petitionsNotifier.value = DateTime.now();
  }
}
