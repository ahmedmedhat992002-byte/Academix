import 'package:acadmix_app/core/localization/app_localizations.dart';
import 'package:acadmix_app/core/repositories/notifications_repository.dart';
import 'package:acadmix_app/core/services/notifications_service.dart';
import 'package:acadmix_app/features/dashboard/presentation/widgets/academic_notifications_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('markAsRead decrements unread count, fires notifier, and persists',
      () async {
    final service = NotificationsService.withRepository(
      const SharedPreferencesNotificationsRepository(),
    );

    await service.saveNotifications([
      AcademicNotification(
        id: 'n1',
        titleAr: 'اعتماد التسجيل',
        titleEn: 'Registration Approved',
        messageAr: 'تم اعتماد تسجيلك للفصل الحالي بنجاح.',
        messageEn: 'Your term registration has been approved.',
        timestamp: DateTime(2026, 12, 23, 10, 0),
        type: NotificationType.approval,
        isRead: false,
        targetRoute: '/recommendations',
      ),
      AcademicNotification(
        id: 'n2',
        titleAr: 'إعلان عام',
        titleEn: 'General Notice',
        messageAr: 'تحديث مواعيد الساعات المكتبية.',
        messageEn: 'Office hours schedule updated.',
        timestamp: DateTime(2026, 12, 23, 9, 0),
        type: NotificationType.general,
        isRead: false,
      ),
    ]);

    expect(await service.getUnreadCount(), 2);

    var notified = false;
    void listener() => notified = true;
    NotificationsService.notificationsNotifier.addListener(listener);
    addTearDown(
      () => NotificationsService.notificationsNotifier.removeListener(listener),
    );

    await service.markAsRead('n1');
    expect(notified, isTrue);
    expect(await service.getUnreadCount(), 1);

    // Simulate app restart with a fresh service instance reading SharedPreferences
    final restarted = NotificationsService.withRepository(
      const SharedPreferencesNotificationsRepository(),
    );
    expect(await restarted.getUnreadCount(), 1);
    final loaded = await restarted.getNotifications();
    expect(loaded.firstWhere((n) => n.id == 'n1').isRead, isTrue);
    expect(loaded.firstWhere((n) => n.id == 'n2').isRead, isFalse);
  });

  testWidgets(
      'Tapping notification opens detail sheet, marks read, and decrements badge',
      (tester) async {
    final service = NotificationsService.withRepository(
      const SharedPreferencesNotificationsRepository(),
    );
    await service.saveNotifications([
      AcademicNotification(
        id: 'n_reject',
        titleAr: 'رفض مقرر في التسجيل',
        titleEn: 'Course Rejected',
        messageAr: 'تم رفض مقرر ACC201 بسبب عدم استيفاء المتطلب السابق.',
        messageEn: 'ACC201 was rejected due to missing prerequisite.',
        timestamp: DateTime(2026, 12, 23, 12, 30),
        type: NotificationType.approval,
        isRead: false,
        targetRoute: '/recommendations',
      ),
      AcademicNotification(
        id: 'n_gen',
        titleAr: 'تنبيه أكاديمي',
        titleEn: 'Academic Notice',
        messageAr: 'يرجى مراجعة المرشد قبل نهاية الأسبوع.',
        messageEn: 'Please check with your advisor before weekend.',
        timestamp: DateTime(2026, 12, 23, 11, 0),
        type: NotificationType.general,
        isRead: false,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          AppLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: AcademicNotificationsModal(notificationsService: service),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(await service.getUnreadCount(), 2);
    expect(find.text('رفض مقرر في التسجيل'), findsOneWidget);

    await tester.tap(find.text('رفض مقرر في التسجيل'));
    await tester.pumpAndSettle();

    // Detail sheet opened with full message & target action button
    expect(
      find.text('تم رفض مقرر ACC201 بسبب عدم استيفاء المتطلب السابق.'),
      findsWidgets,
    );
    expect(find.text('فتح التسجيل والمقررات'), findsOneWidget);

    // Unread count decremented immediately and persisted
    expect(await service.getUnreadCount(), 1);
  });
}
