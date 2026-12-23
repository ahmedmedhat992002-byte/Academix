enum AnnouncementAudience { all, advisors, students }

enum AnnouncementStatus { draft, published, hidden }

enum AnnouncementCategory { registration, exams, decision, advising, general }

class Announcement {
  final String id;
  final String authorId;
  final String authorRole; // 'Admin' | 'Advisor'
  final String authorName;
  final String title;
  final String body;
  final AnnouncementCategory category;
  final AnnouncementAudience audience;
  final AnnouncementStatus status;
  final String? linkUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Announcement({
    required this.id,
    required this.authorId,
    required this.authorRole,
    required this.authorName,
    required this.title,
    required this.body,
    this.category = AnnouncementCategory.general,
    this.audience = AnnouncementAudience.all,
    this.status = AnnouncementStatus.published,
    this.linkUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isFromAdmin => authorRole.toLowerCase() == 'admin';

  String sourceLabel(bool isArabic) {
    if (isFromAdmin) {
      return isArabic ? 'الإدارة' : 'Administration';
    }
    return isArabic ? 'المرشد الأكاديمي' : 'Academic Advisor';
  }

  static AnnouncementAudience audienceFromText(Object? raw) {
    return switch (raw?.toString().trim().toLowerCase()) {
      'advisors' || 'adviser' || 'advisor' => AnnouncementAudience.advisors,
      'students' || 'student' => AnnouncementAudience.students,
      _ => AnnouncementAudience.all,
    };
  }

  static String audienceValue(AnnouncementAudience audience) => switch (audience) {
    AnnouncementAudience.all => 'all',
    AnnouncementAudience.advisors => 'advisors',
    AnnouncementAudience.students => 'students',
  };

  static AnnouncementStatus statusFromText(Object? raw) {
    return switch (raw?.toString().trim().toLowerCase()) {
      'draft' => AnnouncementStatus.draft,
      'hidden' => AnnouncementStatus.hidden,
      _ => AnnouncementStatus.published,
    };
  }

  static String statusValue(AnnouncementStatus status) => switch (status) {
    AnnouncementStatus.draft => 'draft',
    AnnouncementStatus.published => 'published',
    AnnouncementStatus.hidden => 'hidden',
  };

  static AnnouncementCategory categoryFromText(Object? raw) {
    return switch (raw?.toString().trim().toLowerCase()) {
      'registration' => AnnouncementCategory.registration,
      'exams' => AnnouncementCategory.exams,
      'decision' => AnnouncementCategory.decision,
      'advising' => AnnouncementCategory.advising,
      _ => AnnouncementCategory.general,
    };
  }

  static String categoryValue(AnnouncementCategory category) => switch (category) {
    AnnouncementCategory.registration => 'registration',
    AnnouncementCategory.exams => 'exams',
    AnnouncementCategory.decision => 'decision',
    AnnouncementCategory.advising => 'advising',
    AnnouncementCategory.general => 'general',
  };

  String categoryLabel(bool isArabic) => switch (category) {
    AnnouncementCategory.registration =>
      isArabic ? 'مواعيد التسجيل' : 'Registration',
    AnnouncementCategory.exams => isArabic ? 'جداول الامتحانات' : 'Exams',
    AnnouncementCategory.decision => isArabic ? 'قرارات رسمية' : 'Decision',
    AnnouncementCategory.advising => isArabic ? 'إرشاد أكاديمي' : 'Advising',
    AnnouncementCategory.general => isArabic ? 'إعلان عام' : 'General',
  };

  String audienceLabel(bool isArabic) => switch (audience) {
    AnnouncementAudience.all =>
      isArabic ? 'الجميع (مرشدين وطلاب)' : 'Everyone',
    AnnouncementAudience.advisors => isArabic ? 'المرشدون فقط' : 'Advisors only',
    AnnouncementAudience.students => isArabic ? 'الطلاب فقط' : 'Students only',
  };

  String statusLabel(bool isArabic) => switch (status) {
    AnnouncementStatus.draft => isArabic ? 'مسودة' : 'Draft',
    AnnouncementStatus.published => isArabic ? 'منشور' : 'Published',
    AnnouncementStatus.hidden => isArabic ? 'مخفي' : 'Hidden',
  };

  Announcement copyWith({
    String? id,
    String? authorId,
    String? authorRole,
    String? authorName,
    String? title,
    String? body,
    AnnouncementCategory? category,
    AnnouncementAudience? audience,
    AnnouncementStatus? status,
    String? linkUrl,
    bool clearLinkUrl = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Announcement(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      authorRole: authorRole ?? this.authorRole,
      authorName: authorName ?? this.authorName,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      audience: audience ?? this.audience,
      status: status ?? this.status,
      linkUrl: clearLinkUrl ? null : (linkUrl ?? this.linkUrl),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'author_id': authorId,
    'author_role': authorRole,
    'author_name': authorName,
    'title': title,
    'body': body,
    'category': categoryValue(category),
    'audience': audienceValue(audience),
    'status': statusValue(status),
    if (linkUrl != null && linkUrl!.trim().isNotEmpty) 'link_url': linkUrl,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Announcement.fromJson(Map<String, dynamic> json) {
    final created =
        DateTime.tryParse(json['created_at']?.toString() ?? '') ??
        DateTime.now();
    final updated =
        DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? created;
    return Announcement(
      id: json['id']?.toString() ?? '',
      authorId: json['author_id']?.toString() ?? '',
      authorRole: json['author_role']?.toString() ?? 'Admin',
      authorName: json['author_name']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      category: categoryFromText(json['category']),
      audience: audienceFromText(json['audience']),
      status: statusFromText(json['status']),
      linkUrl: json['link_url']?.toString(),
      createdAt: created,
      updatedAt: updated,
    );
  }
}
