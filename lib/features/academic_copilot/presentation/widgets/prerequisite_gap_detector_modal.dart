import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';

class PrerequisiteGapDetectorModal extends StatelessWidget {
  final String currentCourseCode;
  final String currentCourseName;
  final String prerequisiteCode;
  final String prerequisiteName;
  final String previousGrade;

  const PrerequisiteGapDetectorModal({
    super.key,
    this.currentCourseCode = 'MIS307',
    this.currentCourseName = 'Database (2)',
    this.prerequisiteCode = 'MIS303',
    this.prerequisiteName = 'Database (1)',
    this.previousGrade = 'C',
  });

  static void show(
    BuildContext context, {
    String currentCourseCode = 'MIS307',
    String currentCourseName = 'Database (2)',
    String prerequisiteCode = 'MIS303',
    String prerequisiteName = 'Database (1)',
    String previousGrade = 'C',
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PrerequisiteGapDetectorModal(
        currentCourseCode: currentCourseCode,
        currentCourseName: currentCourseName,
        prerequisiteCode: prerequisiteCode,
        prerequisiteName: prerequisiteName,
        previousGrade: previousGrade,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    final gaps = [
      {
        'topic': isArabic ? 'استعلامات الربط المتعدد (Complex SQL Joins)' : 'Complex SQL Joins & Subqueries',
        'desc': isArabic
            ? 'مطلوب بشدة في Database 2 لإنشاء الـ Views والإجراءات المخزنة (Stored Procedures).'
            : 'Crucial for Database 2 views and advanced stored procedures.',
        'status': isArabic ? 'فجوة حرجة' : 'Critical Gap',
        'isCritical': true,
        'action': isArabic ? 'فيديو كبسولة 14 دقيقة' : '14-min Micro-Video',
      },
      {
        'topic': isArabic ? 'تحويل الـ ERD إلى مخططات علائقية (Relational Mapping)' : 'ERD to Relational Mapping',
        'desc': isArabic
            ? 'ضروري جداً لفهم هيكلة الجداول الموزعة وتطبيع البيانات المتقدم (BCNF).'
            : 'Essential for understanding distributed schemas and BCNF normalization.',
        'status': isArabic ? 'فجوة متوسطة' : 'Moderate Gap',
        'isCritical': false,
        'action': isArabic ? 'ملخص ومسألة محلولة' : 'Solved Exercise Guide',
      },
      {
        'topic': isArabic ? 'مفهوم المعاملات والأقفال (Transactions & ACID)' : 'Transaction Locking & Isolation',
        'desc': isArabic
            ? 'الأساس النظري لمقرر قواعد البيانات الموزعة والـ Concurrency Control.'
            : 'Theoretical foundation for concurrency control and ACID guarantees.',
        'status': isArabic ? 'مراجعة خفيفة' : 'Quick Refresh',
        'isCritical': false,
        'action': isArabic ? 'كويز سريع 5 أسئلة' : '5-Question Quick Quiz',
      },
    ];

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
                  child: const Icon(Icons.account_tree_outlined, color: AppColors.primaryRoyalBlue, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'كاشف فجوة المتطلبات السابقة' : 'Prerequisite Gap Detector',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      Text(
                        isArabic
                            ? 'تحليل الارتباط الأكاديمي بين $currentCourseCode و $prerequisiteCode'
                            : 'Curricular Link: $currentCourseCode relies on $prerequisiteCode',
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Course Linkage Visual Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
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
                          isArabic ? 'المادة التأسيسية السابقة' : 'Foundational Prerequisite',
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                        ),
                        Text(
                          '$prerequisiteCode ($previousGrade)',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward, color: AppColors.primaryRoyalBlue, size: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          isArabic ? 'المادة الحالية المستهدفة' : 'Target Current Course',
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                        ),
                        Text(
                          currentCourseCode,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryRoyalBlue),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Text(
              isArabic ? 'المفاهيم التأسيسية التي تم رصد فجوة فيها:' : 'Identified Prerequisite Concept Gaps:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
            ),
            const SizedBox(height: 10),

            ...gaps.map((gap) {
              final isCrit = gap['isCritical'] as bool;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCrit ? const Color(0xFFFFFBEB) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isCrit ? const Color(0xFFFDE68A) : AppColors.borderSubtle,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            gap['topic'] as String,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isCrit ? const Color(0xFFFEF2F2) : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            gap['status'] as String,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: isCrit ? AppColors.destructiveRed : AppColors.primaryRoyalBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      gap['desc'] as String,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isArabic ? 'فتح المصدر التعليمي السريع...' : 'Opening micro-topic tutorial...'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.primaryRoyalBlue,
                          ),
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_circle_outline, size: 14, color: AppColors.primaryRoyalBlue),
                          const SizedBox(width: 4),
                          Text(
                            gap['action'] as String,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(isArabic ? 'إغلاق ومتابعة المراجعة' : 'Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
