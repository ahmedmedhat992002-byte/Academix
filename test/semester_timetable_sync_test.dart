import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acadmix_app/core/models/timetable_slot.dart';
import 'package:acadmix_app/core/services/university_database_service.dart';
import 'package:acadmix_app/core/services/notifications_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Empty timetable returns no invented default slots', () async {
    final slots = await UniversityDatabaseService.instance.getSemesterTimetable(
      semester: 'خريف 2026 (Fall 2026)',
    );

    expect(slots, isEmpty);
  });

  test('Saving timetable updates database, publish metadata, and triggers notifier', () async {
    bool notifierFired = false;
    UniversityDatabaseService.timetableUpdateNotifier.addListener(() {
      notifierFired = true;
    });

    final testSlot = TimetableSlot(
      id: 'test_cs101_0',
      courseCode: 'CS101',
      dayNameAr: 'الأحد',
      dayNameEn: 'Sunday',
      dayIndex: 0,
      startTime: '09:00',
      endTime: '11:00',
      isOnline: false,
      hallOrLink: 'مدرج 101',
      instructor: 'أ.د. محمد الشناوي',
      semester: 'خريف 2026 (Fall 2026)',
    );

    await UniversityDatabaseService.instance.saveSemesterTimetable(
      [testSlot],
      publishedBy: 'إدارة الكلية (Admin)',
      semester: 'خريف 2026 (Fall 2026)',
      notifyStudents: true,
    );

    expect(notifierFired, isTrue);

    final retrieved = await UniversityDatabaseService.instance.getSemesterTimetable(
      semester: 'خريف 2026 (Fall 2026)',
    );
    expect(retrieved.length, 1);
    expect(retrieved.first.courseCode, 'CS101');
    expect(retrieved.first.hallOrLink, 'مدرج 101');

    final meta = await UniversityDatabaseService.instance.getLastTimetablePublishInfo();
    expect(meta, isNotNull);
    expect(meta!['publishedBy'], 'إدارة الكلية (Admin)');
    expect(meta['semester'], 'خريف 2026 (Fall 2026)');

    // Verify student receives academic notification
    final notifications = await NotificationsService.instance.getNotifications();
    expect(notifications.any((n) => n.titleAr.contains('الجدول الدراسي')), isTrue);
  });
}
