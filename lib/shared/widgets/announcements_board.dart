import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/announcement.dart';
import '../../core/services/announcements_service.dart';
import '../../core/utils/friendly_error.dart';

class AnnouncementsBoard extends StatefulWidget {
  const AnnouncementsBoard({
    super.key,
    required this.role,
    this.userId,
    this.compact = false,
  });

  final String role; // 'Admin' | 'Advisor' | 'Student'
  final String? userId;
  final bool compact;

  @override
  State<AnnouncementsBoard> createState() => _AnnouncementsBoardState();
}

class _AnnouncementsBoardState extends State<AnnouncementsBoard> {
  List<Announcement> _posts = [];
  bool _loading = true;

  bool get _isAdmin => AnnouncementsService.isAdminRole(widget.role);
  bool get _isAdvisor => AnnouncementsService.isAdvisorRole(widget.role);
  bool get _canPublish => AnnouncementsService.canPublish(widget.role);

  @override
  void initState() {
    super.initState();
    _load();
    AnnouncementsService.announcementsNotifier.addListener(_onUpdated);
  }

  @override
  void dispose() {
    AnnouncementsService.announcementsNotifier.removeListener(_onUpdated);
    super.dispose();
  }

  void _onUpdated() {
    if (mounted) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await AnnouncementsService.instance.getAnnouncements(
      role: widget.role,
      userId: widget.userId,
    );
    if (mounted) {
      setState(() {
        _posts = items;
        _loading = false;
      });
    }
  }

  Future<void> _openEditor({Announcement? existing}) async {
    final ar = AppStrings.of(context).isArabic;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');
    final linkCtrl = TextEditingController(text: existing?.linkUrl ?? '');
    var category = existing?.category ??
        (_isAdvisor
            ? AnnouncementCategory.advising
            : AnnouncementCategory.general);
    var audience = existing?.audience ??
        (_isAdvisor ? AnnouncementAudience.students : AnnouncementAudience.all);
    var status = existing?.status ?? AnnouncementStatus.published;
    var saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => AlertDialog(
          title: Text(
            existing != null
                ? (ar ? 'تعديل المنشور' : 'Edit Announcement')
                : _isAdmin
                    ? (ar ? 'نشر إعلان رسمي' : 'Publish Official Announcement')
                    : (ar ? 'نشر للطلبة' : 'Publish to Students'),
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: titleCtrl,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: ar ? 'عنوان الإعلان' : 'Title',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyCtrl,
                maxLines: 4,
                maxLength: 4000,
                decoration: InputDecoration(
                  labelText: ar ? 'نص الإعلان / التفاصيل' : 'Message / Details',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<AnnouncementCategory>(
                initialValue: category,
                decoration: InputDecoration(
                  labelText: ar ? 'التصنيف' : 'Category',
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final c in AnnouncementCategory.values)
                    DropdownMenuItem(
                      value: c,
                      child: Text(
                        Announcement(
                          id: '',
                          authorId: '',
                          authorRole: widget.role,
                          authorName: '',
                          title: '',
                          body: '',
                          category: c,
                          createdAt: DateTime.now(),
                          updatedAt: DateTime.now(),
                        ).categoryLabel(ar),
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) change(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              if (_isAdmin)
                DropdownButtonFormField<AnnouncementAudience>(
                  initialValue: audience,
                  decoration: InputDecoration(
                    labelText: ar ? 'الجمهور المستهدف' : 'Target Audience',
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final a in AnnouncementAudience.values)
                      DropdownMenuItem(
                        value: a,
                        child: Text(
                          Announcement(
                            id: '',
                            authorId: '',
                            authorRole: 'Admin',
                            authorName: '',
                            title: '',
                            body: '',
                            audience: a,
                            createdAt: DateTime.now(),
                            updatedAt: DateTime.now(),
                          ).audienceLabel(ar),
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) change(() => audience = v);
                  },
                )
              else
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    ar
                        ? 'الجمهور: الطلاب فقط (صلاحية المرشد)'
                        : 'Audience: Students only (Advisor permission)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryNavyDeep,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              DropdownButtonFormField<AnnouncementStatus>(
                initialValue: status,
                decoration: InputDecoration(
                  labelText: ar ? 'حالة النشر' : 'Status',
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final s in AnnouncementStatus.values)
                    DropdownMenuItem(
                      value: s,
                      child: Text(
                        Announcement(
                          id: '',
                          authorId: '',
                          authorRole: widget.role,
                          authorName: '',
                          title: '',
                          body: '',
                          status: s,
                          createdAt: DateTime.now(),
                          updatedAt: DateTime.now(),
                        ).statusLabel(ar),
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) change(() => status = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: linkCtrl,
                decoration: InputDecoration(
                  labelText: ar ? 'رابط مرفق (اختياري)' : 'Link URL (optional)',
                  hintText: 'https://...',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: Text(ar ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      change(() => saving = true);
                      try {
                        await AnnouncementsService.instance.saveAnnouncement(
                          existing: existing,
                          title: titleCtrl.text,
                          body: bodyCtrl.text,
                          category: category,
                          audience: audience,
                          status: status,
                          linkUrl: linkCtrl.text,
                          roleOverride: widget.role,
                          userIdOverride: widget.userId,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        change(() => saving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(friendlyError(e))),
                          );
                        }
                      }
                    },
              child: Text(
                status == AnnouncementStatus.draft
                    ? (ar ? 'حفظ كمسودة' : 'Save Draft')
                    : (ar ? 'نشر' : 'Publish'),
              ),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _toggleStatus(Announcement post, AnnouncementStatus next) async {
    try {
      await AnnouncementsService.instance.saveAnnouncement(
        existing: post,
        title: post.title,
        body: post.body,
        category: post.category,
        audience: post.audience,
        status: next,
        linkUrl: post.linkUrl,
        roleOverride: widget.role,
        userIdOverride: widget.userId,
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
        );
      }
    }
  }

  Future<void> _delete(Announcement post) async {
    try {
      await AnnouncementsService.instance.deleteAnnouncement(
        post,
        roleOverride: widget.role,
        userIdOverride: widget.userId,
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(e))),
        );
      }
    }
  }

  String _formatDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final uid = widget.userId ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.campaign_rounded,
                size: 20,
                color: AppColors.primaryRoyalBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isAdmin
                      ? (ar ? 'إعلانات ومنشورات الإدارة' : 'Admin Announcements')
                      : _isAdvisor
                          ? (ar ? 'الإعلانات والتوجيهات المنشورة' : 'Announcements & Notices')
                          : (ar ? 'إعلانات الكلية والمرشد' : 'Announcements'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
              ),
              if (_canPublish)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryRoyalBlue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.campaign_outlined, size: 16),
                  label: Text(
                    _isAdmin
                        ? (ar ? 'نشر' : 'Publish')
                        : (ar ? 'نشر للطلبة' : 'Publish to Students'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LinearProgressIndicator()
          else if (_posts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                ar ? 'لا توجد إعلانات منشورة حالياً.' : 'No announcements yet.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            )
          else
            for (final post in (widget.compact ? _posts.take(3) : _posts))
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: post.status == AnnouncementStatus.published
                      ? AppColors.surfaceSecondary
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: post.status == AnnouncementStatus.published
                        ? AppColors.borderSubtle
                        : const Color(0xFFFDE68A),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: post.isFromAdmin
                                ? const Color(0xFFE0E7FF)
                                : const Color(0xFFCCFBF1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            post.sourceLabel(ar),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: post.isFromAdmin
                                  ? AppColors.primaryNavyDeep
                                  : AppColors.accentTealDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${post.categoryLabel(ar)} • ${_formatDate(post.createdAt)}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const Spacer(),
                        if (post.status != AnnouncementStatus.published)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              post.statusLabel(ar),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      post.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      post.body,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMain,
                        height: 1.4,
                      ),
                    ),
                    if (post.linkUrl != null && post.linkUrl!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () async {
                          final uri = Uri.tryParse(post.linkUrl!);
                          if (uri != null && await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        child: Text(
                          post.linkUrl!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.primaryRoyalBlue,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                    if (_canPublish &&
                        AnnouncementsService.canManagePost(
                          post,
                          role: widget.role,
                          userId: uid,
                        )) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () => _openEditor(existing: post),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: Text(
                              ar ? 'تعديل' : 'Edit',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _toggleStatus(
                              post,
                              post.status == AnnouncementStatus.published
                                  ? AnnouncementStatus.hidden
                                  : AnnouncementStatus.published,
                            ),
                            icon: Icon(
                              post.status == AnnouncementStatus.published
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 15,
                            ),
                            label: Text(
                              post.status == AnnouncementStatus.published
                                  ? (ar ? 'إخفاء' : 'Hide')
                                  : (ar ? 'إظهار' : 'Publish'),
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.destructiveRed,
                            ),
                            onPressed: () => _delete(post),
                            icon: const Icon(Icons.delete_outline, size: 15),
                            label: Text(
                              ar ? 'حذف' : 'Delete',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
