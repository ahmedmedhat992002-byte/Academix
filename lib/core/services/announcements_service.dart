import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/supabase_config.dart';
import '../logging/app_logger.dart';
import '../models/announcement.dart';

class AnnouncementsService {
  AnnouncementsService._();
  static final AnnouncementsService instance = AnnouncementsService._();

  static const String _kLocalKey = 'academix_announcements_db';

  static final ValueNotifier<int> announcementsNotifier = ValueNotifier<int>(0);

  /// Cached published student-targeted announcements for chatbot context.
  static List<Announcement> cachedStudentAnnouncements = const [];

  static bool isAdminRole(String role) => role.trim().toLowerCase() == 'admin';

  static bool isAdvisorRole(String role) {
    final r = role.trim().toLowerCase();
    return r == 'advisor' || r == 'adviser';
  }

  static bool canPublish(String role) => isAdminRole(role) || isAdvisorRole(role);

  static bool canManagePost(
    Announcement post, {
    required String role,
    required String userId,
  }) {
    if (isAdminRole(role)) return true;
    if (isAdvisorRole(role)) {
      return !post.isFromAdmin && post.authorId == userId;
    }
    return false;
  }

  /// Pure audience & status filter matching Supabase RLS policies.
  static List<Announcement> filterForRole(
    List<Announcement> posts, {
    required String role,
    String? userId,
  }) {
    if (isAdminRole(role)) {
      return List<Announcement>.from(posts)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    if (isAdvisorRole(role)) {
      return posts.where((p) {
        if (userId != null && userId.isNotEmpty && p.authorId == userId) {
          return true;
        }
        return p.status == AnnouncementStatus.published &&
            (p.audience == AnnouncementAudience.all ||
                p.audience == AnnouncementAudience.advisors);
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    // Student: only published posts targeted at students or everyone.
    return posts.where((p) {
      return p.status == AnnouncementStatus.published &&
          (p.audience == AnnouncementAudience.all ||
              p.audience == AnnouncementAudience.students);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  String _currentUserId() {
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      return SupabaseConfig.client!.auth.currentUser!.id;
    }
    return 'local-${SupabaseConfig.role.toLowerCase()}';
  }

  Future<List<Announcement>> _readLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLocalKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Announcement.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (error, stack) {
      AppLogger.warning('announcements.readLocal', error, stack);
      return [];
    }
  }

  Future<void> _writeLocal(List<Announcement> posts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLocalKey,
      jsonEncode(posts.map((p) => p.toJson()).toList()),
    );
  }

  Future<List<Announcement>> getAnnouncements({
    String? role,
    String? userId,
  }) async {
    final effectiveRole = role ?? SupabaseConfig.role;
    final effectiveUid = userId ?? _currentUserId();

    List<Announcement> all = [];
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      try {
        final rows = await SupabaseConfig.client!
            .from('announcements')
            .select()
            .order('created_at', ascending: false)
            .limit(100);
        all = (rows as List)
            .map(
              (r) => Announcement.fromJson(Map<String, dynamic>.from(r as Map)),
            )
            .toList();
      } catch (error, stack) {
        // Graceful empty fallback if migration not yet applied.
        AppLogger.warning('announcements.fetchRemote', error, stack);
        all = await _readLocal();
      }
    } else {
      all = await _readLocal();
    }

    final filtered = filterForRole(
      all,
      role: effectiveRole,
      userId: effectiveUid,
    );

    if (!isAdminRole(effectiveRole) && !isAdvisorRole(effectiveRole)) {
      cachedStudentAnnouncements = filtered;
    } else {
      cachedStudentAnnouncements = filterForRole(all, role: 'Student');
    }
    return filtered;
  }

  Future<Announcement> saveAnnouncement({
    Announcement? existing,
    required String title,
    required String body,
    required AnnouncementCategory category,
    required AnnouncementAudience audience,
    required AnnouncementStatus status,
    String? linkUrl,
    String? roleOverride,
    String? userIdOverride,
    String? authorNameOverride,
  }) async {
    final role = roleOverride ?? SupabaseConfig.role;
    final uid = userIdOverride ?? _currentUserId();

    if (!canPublish(role)) {
      throw StateError('Only Admin or Advisor can publish announcements.');
    }
    if (isAdvisorRole(role) && audience != AnnouncementAudience.students) {
      throw StateError('Advisors can only publish announcements to students.');
    }
    if (existing != null &&
        !canManagePost(existing, role: role, userId: uid)) {
      throw StateError('You can only edit your own announcements.');
    }

    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    if (cleanTitle.isEmpty || cleanBody.isEmpty) {
      throw const FormatException('Title and message body are required.');
    }

    final cleanLink = linkUrl?.trim().isNotEmpty == true ? linkUrl!.trim() : null;
    final now = DateTime.now();
    final authorRole = isAdminRole(role) ? 'Admin' : 'Advisor';
    final authorName =
        authorNameOverride ??
        SupabaseConfig.client?.auth.currentUser?.userMetadata?['full_name']
            ?.toString() ??
        (isAdminRole(role) ? 'Administration' : 'Academic Advisor');

    final post = Announcement(
      id: existing?.id ?? 'ann_${now.millisecondsSinceEpoch}',
      authorId: existing?.authorId ?? uid,
      authorRole: existing?.authorRole ?? authorRole,
      authorName: existing?.authorName ?? authorName,
      title: cleanTitle,
      body: cleanBody,
      category: category,
      audience: isAdvisorRole(role) ? AnnouncementAudience.students : audience,
      status: status,
      linkUrl: cleanLink,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      final client = SupabaseConfig.client!;
      final payload = {
        'id': post.id,
        'author_id': post.authorId,
        'author_role': post.authorRole,
        'author_name': post.authorName,
        'title': post.title,
        'body': post.body,
        'category': Announcement.categoryValue(post.category),
        'audience': Announcement.audienceValue(post.audience),
        'status': Announcement.statusValue(post.status),
        'link_url': post.linkUrl,
        'updated_at': post.updatedAt.toIso8601String(),
      };
      if (existing == null) {
        await client.from('announcements').insert({
          ...payload,
          'created_at': post.createdAt.toIso8601String(),
        });
      } else {
        await client.from('announcements').update(payload).eq('id', post.id);
      }
    }

    final local = await _readLocal();
    final idx = local.indexWhere((p) => p.id == post.id);
    if (idx >= 0) {
      local[idx] = post;
    } else {
      local.insert(0, post);
    }
    await _writeLocal(local);
    announcementsNotifier.value++;
    return post;
  }

  Future<void> deleteAnnouncement(
    Announcement post, {
    String? roleOverride,
    String? userIdOverride,
  }) async {
    final role = roleOverride ?? SupabaseConfig.role;
    final uid = userIdOverride ?? _currentUserId();
    if (!canManagePost(post, role: role, userId: uid)) {
      throw StateError('You do not have permission to delete this post.');
    }
    if (!SupabaseConfig.demo && SupabaseConfig.client?.auth.currentUser != null) {
      await SupabaseConfig.client!
          .from('announcements')
          .delete()
          .eq('id', post.id);
    }
    final local = await _readLocal();
    local.removeWhere((p) => p.id == post.id);
    await _writeLocal(local);
    announcementsNotifier.value++;
  }
}
