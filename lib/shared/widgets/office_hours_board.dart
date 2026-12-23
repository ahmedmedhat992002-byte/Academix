import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/university_database_service.dart';
import '../../core/utils/friendly_error.dart';

class OfficeHoursBoard extends StatefulWidget {
  const OfficeHoursBoard({
    super.key,
    required this.role,
    this.userId,
  });

  final String role; // 'Admin' | 'Advisor' | 'Student'
  final String? userId;

  @override
  State<OfficeHoursBoard> createState() => _OfficeHoursBoardState();
}

class _OfficeHoursBoardState extends State<OfficeHoursBoard> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  bool get _canManage {
    final r = widget.role.trim().toLowerCase();
    return r == 'admin' || r == 'advisor' || r == 'adviser';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await UniversityDatabaseService.instance.getAdvisorOfficeHours(
      role: widget.role,
      userId: widget.userId,
    );
    if (mounted) {
      setState(() {
        _items = rows;
        _loading = false;
      });
    }
  }

  Future<void> _openEditor({Map<String, dynamic>? existing}) async {
    final ar = AppStrings.of(context).isArabic;
    final titleCtrl = TextEditingController(
      text: existing?['title']?.toString() ?? '',
    );
    final dayCtrl = TextEditingController(
      text: existing?['day_name']?.toString() ?? '',
    );
    final timeCtrl = TextEditingController(
      text: existing?['time_range']?.toString() ?? '',
    );
    final locCtrl = TextEditingController(
      text: existing?['location_or_link']?.toString() ?? '',
    );
    var status = existing?['status']?.toString() ?? 'published';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => AlertDialog(
          title: Text(
            existing != null
                ? (ar ? 'تعديل الساعات المكتبية' : 'Edit Office Hours')
                : (ar ? 'إضافة ساعات مكتبية / لقاء إرشادي' : 'Add Office Hours'),
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: ar ? 'العنوان / الموضوع' : 'Title',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dayCtrl,
                decoration: InputDecoration(
                  labelText: ar ? 'اليوم' : 'Day',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: timeCtrl,
                decoration: InputDecoration(
                  labelText: ar ? 'الوقت (مثال: 10:00 - 12:00)' : 'Time range',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: locCtrl,
                decoration: InputDecoration(
                  labelText: ar ? 'المكان أو الرابط' : 'Location or link',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: InputDecoration(
                  labelText: ar ? 'الحالة' : 'Status',
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'published',
                    child: Text(ar ? 'منشور للطلبة' : 'Published'),
                  ),
                  DropdownMenuItem(
                    value: 'draft',
                    child: Text(ar ? 'مسودة' : 'Draft'),
                  ),
                  DropdownMenuItem(
                    value: 'hidden',
                    child: Text(ar ? 'مخفي' : 'Hidden'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) change(() => status = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ar ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty ||
                    dayCtrl.text.trim().isEmpty ||
                    timeCtrl.text.trim().isEmpty) {
                  return;
                }
                try {
                  await UniversityDatabaseService.instance
                      .saveAdvisorOfficeHour(
                        id: existing?['id']?.toString(),
                        title: titleCtrl.text,
                        dayName: dayCtrl.text,
                        timeRange: timeCtrl.text,
                        locationOrLink: locCtrl.text,
                        status: status,
                        roleOverride: widget.role,
                        userIdOverride: widget.userId,
                      );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(friendlyError(e))),
                    );
                  }
                }
              },
              child: Text(ar ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    if (!_canManage && !_loading && _items.isEmpty) {
      return const SizedBox.shrink();
    }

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
                Icons.schedule_rounded,
                size: 20,
                color: AppColors.accentTeal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ar
                      ? 'الساعات المكتبية ومواعيد الإرشاد'
                      : 'Advisor Office Hours & Meetings',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
              ),
              if (_canManage)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accentTeal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(
                    ar ? 'إضافة موعد' : 'Add Slot',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_loading)
            const LinearProgressIndicator()
          else if (_items.isEmpty)
            Text(
              ar
                  ? 'لا توجد ساعات مكتبية مضافة بعد.'
                  : 'No office hours scheduled yet.',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            )
          else
            for (final item in _items)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['title']?.toString() ?? '',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              item['day_name'],
                              item['time_range'],
                              item['location_or_link'],
                              if (_canManage && item['status'] != 'published')
                                item['status'],
                            ]
                                .whereType<String>()
                                .where((s) => s.trim().isNotEmpty)
                                .join(' • '),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_canManage &&
                        (widget.role.toLowerCase() == 'admin' ||
                            item['advisor_id']?.toString() == widget.userId)) ...[
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _openEditor(existing: item),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: AppColors.destructiveRed,
                        ),
                        onPressed: () async {
                          await UniversityDatabaseService.instance
                              .deleteAdvisorOfficeHour(
                                item['id'].toString(),
                                roleOverride: widget.role,
                              );
                          await _load();
                        },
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
