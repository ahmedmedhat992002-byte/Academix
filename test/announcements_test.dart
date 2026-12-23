import 'dart:convert';

import 'package:acadmix_app/core/config/supabase_config.dart';
import 'package:acadmix_app/core/models/announcement.dart';
import 'package:acadmix_app/core/services/announcements_service.dart';
import 'package:acadmix_app/features/academic_copilot/data/gemini_chat_service.dart';
import 'package:acadmix_app/features/onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'package:acadmix_app/shared/widgets/announcements_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SupabaseConfig.demo = true;
    SharedPreferences.setMockInitialValues({});
    AnnouncementsService.cachedStudentAnnouncements = const [];
  });

  tearDown(() {
    SupabaseConfig.demo = false;
    AnnouncementsService.cachedStudentAnnouncements = const [];
  });

  final now = DateTime(2026, 12, 23, 12, 0);

  List<Announcement> samplePosts() => [
    Announcement(
      id: 'a1',
      authorId: 'admin-1',
      authorRole: 'Admin',
      authorName: 'Administration',
      title: 'Exam Schedule Published',
      body: 'Check your exam dates.',
      category: AnnouncementCategory.exams,
      audience: AnnouncementAudience.all,
      status: AnnouncementStatus.published,
      createdAt: now,
      updatedAt: now,
    ),
    Announcement(
      id: 'a2',
      authorId: 'admin-1',
      authorRole: 'Admin',
      authorName: 'Administration',
      title: 'Advisors Meeting',
      body: 'Internal advisor briefing.',
      category: AnnouncementCategory.decision,
      audience: AnnouncementAudience.advisors,
      status: AnnouncementStatus.published,
      createdAt: now,
      updatedAt: now,
    ),
    Announcement(
      id: 'a3',
      authorId: 'admin-1',
      authorRole: 'Admin',
      authorName: 'Administration',
      title: 'Draft Notice',
      body: 'Not ready yet.',
      audience: AnnouncementAudience.students,
      status: AnnouncementStatus.draft,
      createdAt: now,
      updatedAt: now,
    ),
    Announcement(
      id: 'a4',
      authorId: 'adv-1',
      authorRole: 'Advisor',
      authorName: 'Dr. Advisor',
      title: 'Office Hours',
      body: 'Sunday 10-12.',
      category: AnnouncementCategory.advising,
      audience: AnnouncementAudience.students,
      status: AnnouncementStatus.published,
      createdAt: now,
      updatedAt: now,
    ),
    Announcement(
      id: 'a5',
      authorId: 'adv-1',
      authorRole: 'Advisor',
      authorName: 'Dr. Advisor',
      title: 'Hidden Advisor Note',
      body: 'Hidden from students.',
      audience: AnnouncementAudience.students,
      status: AnnouncementStatus.hidden,
      createdAt: now,
      updatedAt: now,
    ),
  ];

  group('Announcements audience & role permissions', () {
    test('student sees only published posts targeted at students or everyone', () {
      final visible = AnnouncementsService.filterForRole(
        samplePosts(),
        role: 'Student',
        userId: 'stu-1',
      );
      expect(visible.map((p) => p.id), ['a1', 'a4']);
    });

    test('advisor sees everyone/advisors published posts + own posts only', () {
      final adv1Visible = AnnouncementsService.filterForRole(
        samplePosts(),
        role: 'Advisor',
        userId: 'adv-1',
      );
      expect(adv1Visible.map((p) => p.id), ['a1', 'a2', 'a4', 'a5']);

      final adv2Visible = AnnouncementsService.filterForRole(
        samplePosts(),
        role: 'Advisor',
        userId: 'adv-2',
      );
      expect(adv2Visible.map((p) => p.id), ['a1', 'a2']);
    });

    test('advisor cannot target advisors/all and cannot edit admin posts',
        () async {
      final service = AnnouncementsService.instance;
      expect(
        () => service.saveAnnouncement(
          title: 'Test',
          body: 'Body',
          category: AnnouncementCategory.general,
          audience: AnnouncementAudience.advisors,
          status: AnnouncementStatus.published,
          roleOverride: 'Advisor',
          userIdOverride: 'adv-1',
        ),
        throwsStateError,
      );

      final adminPost = samplePosts().first;
      expect(
        AnnouncementsService.canManagePost(
          adminPost,
          role: 'Advisor',
          userId: 'adv-1',
        ),
        isFalse,
      );
      expect(
        () => service.deleteAnnouncement(
          adminPost,
          roleOverride: 'Advisor',
          userIdOverride: 'adv-1',
        ),
        throwsStateError,
      );
    });

    test('student cannot publish announcements', () async {
      expect(AnnouncementsService.canPublish('Student'), isFalse);
      expect(
        () => AnnouncementsService.instance.saveAnnouncement(
          title: 'Hack',
          body: 'Body',
          category: AnnouncementCategory.general,
          audience: AnnouncementAudience.students,
          status: AnnouncementStatus.published,
          roleOverride: 'Student',
          userIdOverride: 'stu-1',
        ),
        throwsStateError,
      );
    });

    test('chatbot context includes cached student announcement titles and dates',
        () {
      AnnouncementsService.cachedStudentAnnouncements = [samplePosts().first];
      final ctx = GeminiChatService.buildContext(
        const AcademicProfileState(),
        now: now,
      );
      expect(ctx, contains('Exam Schedule Published'));
      expect(ctx, contains('2026-12-23'));
    });
  });

  group('AnnouncementsBoard widget', () {
    testWidgets('student sees source & date with no publish button', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'academix_announcements_db': jsonEncode(
          samplePosts().map((e) => e.toJson()).toList(),
        ),
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AnnouncementsBoard(role: 'Student', userId: 'stu-1'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Exam Schedule Published'), findsOneWidget);
      expect(find.text('Office Hours'), findsOneWidget);
      expect(find.text('Advisors Meeting'), findsNothing);
      expect(find.text('Draft Notice'), findsNothing);
      expect(find.text('Administration'), findsOneWidget);
      expect(find.text('Academic Advisor'), findsOneWidget);
      expect(find.textContaining('2026-12-23'), findsWidgets);
      expect(find.text('Publish'), findsNothing);
      expect(find.text('Publish to Students'), findsNothing);
    });

    testWidgets('admin and advisor see their respective publish buttons', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AnnouncementsBoard(role: 'Admin', userId: 'admin-1'),
                AnnouncementsBoard(role: 'Advisor', userId: 'adv-1'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Publish'), findsOneWidget);
      expect(find.text('Publish to Students'), findsOneWidget);
    });
  });
}
