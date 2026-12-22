import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acadmix_app/core/models/academic_petition.dart';
import 'package:acadmix_app/core/services/academic_petitions_service.dart';
import 'package:acadmix_app/core/services/notifications_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Academic petition submission, persistence, and advisor review lifecycle', () async {
    bool notifierFired = false;
    AcademicPetitionsService.petitionsNotifier.addListener(() {
      notifierFired = true;
    });

    final service = AcademicPetitionsService.instance;

    // 1. Submit petition
    final petition = AcademicPetition(
      id: 'pet_001',
      studentId: '2023001',
      studentName: 'أحمد محمود',
      type: PetitionType.absenceExcuse,
      courseCode: 'CS201',
      reason: 'عذر طبي رسمي لغياب المحاضرة رقم 4',
      submittedAt: DateTime.now(),
      status: 'pending',
    );

    await service.submitPetition(petition);
    expect(notifierFired, isTrue);

    // 2. Fetch student petitions
    final studentPetitions = await service.getStudentPetitions('2023001');
    expect(studentPetitions.length, 1);
    expect(studentPetitions.first.courseCode, 'CS201');
    expect(studentPetitions.first.status, 'pending');

    // 3. Advisor reviews and approves petition
    notifierFired = false;
    await service.reviewPetition(
      petitionId: 'pet_001',
      status: 'approved',
      feedback: 'تم قبول العذر الطبي واعتماده رسمياً',
      reviewerRole: 'د. خالد عبد الرحيم (المرشد الأكاديمي)',
    );
    expect(notifierFired, isTrue);

    // 4. Verify petition status updated
    final updatedList = await service.getStudentPetitions('2023001');
    expect(updatedList.first.status, 'approved');
    expect(updatedList.first.advisorFeedback, contains('تم قبول العذر'));

    // 5. Verify local notification sent to student
    final notifications = await NotificationsService.instance.getNotifications();
    expect(notifications.any((n) => n.titleAr.contains('اعتماد وقبول الالتماس الأكاديمي')), isTrue);
  });
}
