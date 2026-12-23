import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/academic_copilot_data.dart';

class AssignmentBreakdownModal extends StatefulWidget {
  final String title;

  const AssignmentBreakdownModal({
    super.key,
    this.title = 'E-Commerce System Design & Prototype',
  });

  static void show(BuildContext context, {String title = 'E-Commerce System Design & Prototype'}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AssignmentBreakdownModal(title: title),
    );
  }

  @override
  State<AssignmentBreakdownModal> createState() => _AssignmentBreakdownModalState();
}

class _AssignmentBreakdownModalState extends State<AssignmentBreakdownModal> {
  late List<AssignmentTaskMilestone> _milestones;

  @override
  void initState() {
    super.initState();
    _milestones = [
      AssignmentTaskMilestone(
        dayLabel: 'Day 1-2',
        titleEn: 'Problem Definition & Literature Review',
        titleAr: 'تحديد المشكلة ومراجعة الدراسات السابقة',
        descriptionEn: 'Formulate scope, business problem, and review 3 related academic case studies.',
        descriptionAr: 'صياغة نطاق المشروع، والمشكلة الإدارية، ومراجعة 3 دراسات حالة سابقة.',
        estimatedHours: 4,
        isCompleted: true,
      ),
      AssignmentTaskMilestone(
        dayLabel: 'Day 3',
        titleEn: 'Functional Requirements & User Stories',
        titleAr: 'المتطلبات الوظيفية وقصص المستخدم (User Stories)',
        descriptionEn: 'List core system modules: Authentication, Catalog, Cart, and Payment Gateway.',
        descriptionAr: 'تحديد الوظائف الأساسية: تسجيل الدخول، كتالوج المنتجات، سلة الشراء، وبوابة الدفع.',
        estimatedHours: 3,
        isCompleted: true,
      ),
      AssignmentTaskMilestone(
        dayLabel: 'Day 4-5',
        titleEn: 'Database Schema & ERD Architecture',
        titleAr: 'رسم الـ ERD وتصميم مخطط قواعد البيانات',
        descriptionEn: 'Create normalized tables in 3NF and define foreign key relationships.',
        descriptionAr: 'بناء الجداول في الشكل الطبيعي الثالث (3NF) وتحديد مفاتيح الربط (Foreign Keys).',
        estimatedHours: 5,
        isCompleted: false,
      ),
      AssignmentTaskMilestone(
        dayLabel: 'Day 6',
        titleEn: 'Interactive Wireframe Prototype',
        titleAr: 'تصميم النموذج التفاعلي (Figma / Prototype)',
        descriptionEn: 'Design clean screens following Material 3 guidelines and user flow.',
        descriptionAr: 'تصميم الشاشات الرئيسية مع مراعاة سهولة الاستخدام وتوافق الموبايل والويب.',
        estimatedHours: 4,
        isCompleted: false,
      ),
      AssignmentTaskMilestone(
        dayLabel: 'Day 7',
        titleEn: 'Report Formatting & Final Deliverable Review',
        titleAr: 'تنسيق التقرير النهائي والمراجعة قبل التسليم',
        descriptionEn: 'Compile PDF report, add faculty cover page, references, and proofread.',
        descriptionAr: 'تجميع التقرير في ملف PDF منسق، كتابة الغلاف الرسمي، ومراجعة تسليم الموعد النهائي.',
        estimatedHours: 2,
        isCompleted: false,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    final completedCount = _milestones.where((m) => m.isCompleted).length;
    final progress = _milestones.isEmpty ? 0.0 : completedCount / _milestones.length;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.splitscreen_outlined, color: AppColors.primaryRoyalBlue, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'مُفكك المشروعات والأبحاث الذكي' : 'AI Assignment Breakdown',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      Text(
                        widget.title,
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Progress Bar
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isArabic ? 'مستوى الإنجاز في المشروع:' : 'Assignment Progress:',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$completedCount / ${_milestones.length} (${(progress * 100).toInt()}%)',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentTeal),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Text(
              isArabic ? 'المهام اليومية المقسمة على مدار الأسبوع:' : 'Daily Milestones Breakdown:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
            ),
            const SizedBox(height: 10),

            ...List.generate(_milestones.length, (idx) {
              final m = _milestones[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: m.isCompleted ? AppColors.scaffoldBackground : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: m.isCompleted ? AppColors.accentTeal : AppColors.borderSubtle,
                    width: m.isCompleted ? 1.5 : 1,
                  ),
                ),
                child: CheckboxListTile(
                  value: m.isCompleted,
                  activeColor: AppColors.accentTeal,
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isArabic ? m.titleAr : m.titleEn,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            decoration: m.isCompleted ? TextDecoration.lineThrough : null,
                            color: m.isCompleted ? AppColors.textMuted : AppColors.textMain,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          m.dayLabel,
                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    isArabic ? m.descriptionAr : m.descriptionEn,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  onChanged: (val) {
                    setState(() {
                      m.isCompleted = val ?? false;
                    });
                  },
                ),
              );
            }),

            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(isArabic ? 'حفظ التقدم' : 'Save Progress'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
