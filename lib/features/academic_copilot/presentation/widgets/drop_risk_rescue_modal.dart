import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';

class DropRiskRescueModal extends StatelessWidget {
  final String courseCode;
  final String courseName;
  final double currentScore;

  const DropRiskRescueModal({
    super.key,
    this.courseCode = 'MIS302',
    this.courseName = 'Structured Programming',
    double? currentScore,
    double? currentCourseworkGrade,
  }) : currentScore = currentScore ?? currentCourseworkGrade ?? 48.0;

  static void show(
    BuildContext context, {
    String courseCode = 'MIS302',
    String courseName = 'Structured Programming',
    double? currentScore,
    double? currentCourseworkGrade,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DropRiskRescueModal(
        courseCode: courseCode,
        courseName: courseName,
        currentScore: currentScore ?? currentCourseworkGrade ?? 48.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    final rescueDays = [
      {
        'day': isArabic ? 'اليوم 1-2' : 'Day 1-2',
        'title': isArabic ? 'تفكيك الأساسيات المفقودة' : 'Deconstruct Core Foundation',
        'desc': isArabic
            ? 'مراجعة أول 3 محاضرات واستخدام كبسولات الـ Micro-Topics لحل مشكلة كتابة الـ Loops والـ Functions.'
            : 'Review first 3 lecture slide-decks and solve 15 foundational coding exercises.',
        'icon': Icons.menu_book_outlined,
      },
      {
        'day': isArabic ? 'اليوم 3-4' : 'Day 3-4',
        'title': isArabic ? 'حل امتحانات الميدترم السابقة' : 'Past Midterm Exam Drills',
        'desc': isArabic
            ? 'حل 3 نماذج امتحانات سابقة لنفس الدكتور لمعرفة نمط الأسئلة المتكررة وتدريب اليد.'
            : 'Solve 3 previous midterm exams from crowdsourced top notes under timed conditions.',
        'icon': Icons.assignment_turned_in_outlined,
      },
      {
        'day': isArabic ? 'اليوم 5' : 'Day 5',
        'title': isArabic ? 'جلسة تبادل أقران (P2P Study)' : 'Peer-to-Peer Study Session',
        'desc': isArabic
            ? 'جلسة مدتها 45 دقيقة مع زميل متفوق مرشح لك من شبكة الأقران لشرح الجزئيات الصعبة.'
            : '45-minute synchronized review session with your matched peer mentor.',
        'icon': Icons.people_outline,
      },
      {
        'day': isArabic ? 'اليوم 6-7' : 'Day 6-7',
        'title': isArabic ? 'محاكاة الفاينال وساعات الأستاذ المكتبية' : 'Mock Assessment & Office Hours',
        'desc': isArabic
            ? 'حضور الساعات المكتبية لدكتور المادة مع الأسئلة المحددة، وعمل Quiz تجريبي 10 أسئلة على الأبلكيشن.'
            : 'Generate 10-question MCQ quiz on Acadmix and attend professor virtual office hours.',
        'icon': Icons.auto_awesome,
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

            // Alert Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.warning_amber_rounded, color: AppColors.destructiveRed, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'إنذار مبكر: مؤشر خطر في المادة' : 'Early Drop / Fail Risk Alert',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF991B1B)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isArabic
                              ? 'نتائج أول شهرين في $courseCode ($courseName) تشير لاحتمال التعثر إذا لم يتم التدخل.'
                              : 'Midterm & quiz trend in $courseCode shows potential risk without rapid intervention.',
                          style: const TextStyle(fontSize: 11, color: Color(0xFFB91C1C)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.primaryRoyalBlue, size: 20),
                const SizedBox(width: 8),
                Text(
                  isArabic ? 'خطة الإنقاذ السريعة خلال 7 أيام (AI Rescue Plan)' : '7-Day AI Rapid Rescue Plan',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain),
                ),
              ],
            ),
            const SizedBox(height: 12),

            ...rescueDays.map((step) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Icon(step['icon'] as IconData, size: 18, color: AppColors.primaryRoyalBlue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  step['title'] as String,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  step['day'] as String,
                                  style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step['desc'] as String,
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 14),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isArabic ? 'تم تفعيل خطة الإنقاذ وإضافتها لجدول المذاكرة بنجاح!' : 'Rescue plan activated and synced to schedule!'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.emeraldGreen,
                    ),
                  );
                },
                icon: const Icon(Icons.bolt, size: 18),
                label: Text(isArabic ? 'تفعيل خطة الإنقاذ والمتابعة اليومية' : 'Activate Rescue Protocol'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
