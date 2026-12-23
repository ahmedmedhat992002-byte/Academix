import '../../onboarding/data/academix_courses_catalog.dart';
import '../../onboarding/data/models/academic_course.dart';
import '../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import 'analytics_tools_helper.dart';

class PredictionFactor {
  final String titleAr;
  final String titleEn;
  final double impactPercent;
  final bool isPositive;

  const PredictionFactor({
    required this.titleAr,
    required this.titleEn,
    required this.impactPercent,
    required this.isPositive,
  });
}

class CourseSuccessPrediction {
  final String courseCode;
  final String courseName;
  final int probabilityPercent;
  final String predictedGrade;
  final String confidenceLevel;
  final List<PredictionFactor> factors;
  final List<String> strategicTips;
  final String? summaryAr;
  final String? summaryEn;

  const CourseSuccessPrediction({
    required this.courseCode,
    required this.courseName,
    required this.probabilityPercent,
    required this.predictedGrade,
    required this.confidenceLevel,
    required this.factors,
    required this.strategicTips,
    this.summaryAr,
    this.summaryEn,
  });
}

class CourseSuccessPredictorService {
  CourseSuccessPredictorService._();
  static final CourseSuccessPredictorService instance =
      CourseSuccessPredictorService._();

  CourseSuccessPrediction predict({
    required String courseCode,
    required AcademicProfileState profile,
    required bool isArabic,
    String targetGrade = 'A',
    double? courseworkScoreOutOf50,
    int weeklyStudyHours = 6,
    DateTime? now,
  }) {
    final course = AcademixCoursesCatalog.allCourses.firstWhere(
      (c) => c.code == courseCode,
      orElse: () => AcademicCourse(
        code: courseCode,
        nameEn: courseCode,
        nameAr: courseCode,
        credits: 3,
        category: 'Major',
      ),
    );

    double baseScore = 62.0;
    final gpa = profile.cumulativeGpa;
    final passed = profile.passedCoursesWithGrades;
    final factors = <PredictionFactor>[];

    // 1. Cumulative GPA (only if student actually has graded courses)
    if (passed.isEmpty) {
      factors.add(
        const PredictionFactor(
          titleAr: 'لا توجد تقديرات سابقة مسجلة بعد — التقدير يعتمد على مدخلاتك الحالية',
          titleEn: 'No prior graded courses recorded yet; estimate uses current inputs',
          impactPercent: 0,
          isPositive: true,
        ),
      );
    } else if (gpa >= 3.5) {
      baseScore += 16;
      factors.add(
        PredictionFactor(
          titleAr: 'معدل تراكمي متميز (${gpa.toStringAsFixed(2)}) يعزز احتمالية التفوق',
          titleEn: 'High cumulative GPA (${gpa.toStringAsFixed(2)}) supports strong mastery',
          impactPercent: 16,
          isPositive: true,
        ),
      );
    } else if (gpa >= 3.0) {
      baseScore += 10;
      factors.add(
        PredictionFactor(
          titleAr: 'معدل تراكمي جيد جداً (${gpa.toStringAsFixed(2)}) يثبت استقرار الأداء',
          titleEn: 'Very good GPA (${gpa.toStringAsFixed(2)}) shows steady consistency',
          impactPercent: 10,
          isPositive: true,
        ),
      );
    } else if (gpa >= 2.0) {
      baseScore += 3;
      factors.add(
        PredictionFactor(
          titleAr: 'معدل تراكمي متوسط (${gpa.toStringAsFixed(2)}) يحتاج دعماً في أعمال السنة',
          titleEn: 'Average GPA (${gpa.toStringAsFixed(2)}) needs extra coursework focus',
          impactPercent: 3,
          isPositive: true,
        ),
      );
    } else {
      baseScore -= 14;
      factors.add(
        PredictionFactor(
          titleAr: 'انخفاض المعدل التراكمي (${gpa.toStringAsFixed(2)}) يمثل عامل مخاطرة مبكر',
          titleEn: 'Low GPA (${gpa.toStringAsFixed(2)}) flags early academic risk',
          impactPercent: 14,
          isPositive: false,
        ),
      );
    }

    // 2. Coursework score if entered by the student
    if (courseworkScoreOutOf50 != null) {
      final cw = courseworkScoreOutOf50.clamp(0.0, 50.0);
      if (cw >= 40) {
        baseScore += 14;
        factors.add(
          PredictionFactor(
            titleAr: 'أعمال سنة قوية (${cw.toStringAsFixed(1)}/50) تضعك في منطقة الأمان',
            titleEn: 'Strong coursework (${cw.toStringAsFixed(1)}/50) builds a safe buffer',
            impactPercent: 14,
            isPositive: true,
          ),
        );
      } else if (cw >= 30) {
        baseScore += 6;
        factors.add(
          PredictionFactor(
            titleAr: 'أعمال سنة متوسطة (${cw.toStringAsFixed(1)}/50) وتحتاج أداءً جيداً بالفاينال',
            titleEn: 'Moderate coursework (${cw.toStringAsFixed(1)}/50) needs a solid final',
            impactPercent: 6,
            isPositive: true,
          ),
        );
      } else {
        baseScore -= 12;
        factors.add(
          PredictionFactor(
            titleAr: 'أعمال سنة منخفضة (${cw.toStringAsFixed(1)}/50) تتطلب تعويضاً مكثفاً',
            titleEn: 'Low coursework (${cw.toStringAsFixed(1)}/50) requires intensive recovery',
            impactPercent: 12,
            isPositive: false,
          ),
        );
      }
    }

    // 3. Prerequisites mastery
    final prereqs = course.prerequisites;
    if (prereqs.isNotEmpty) {
      for (final p in prereqs) {
        final grade = passed[p]?.toUpperCase() ?? '';
        if (grade.startsWith('A')) {
          baseScore += 8;
          factors.add(
            PredictionFactor(
              titleAr: 'تفوق في المتطلب السابق $p بتقدير $grade',
              titleEn: 'Strong foundation in prerequisite $p ($grade)',
              impactPercent: 8,
              isPositive: true,
            ),
          );
        } else if (grade.startsWith('B')) {
          baseScore += 4;
          factors.add(
            PredictionFactor(
              titleAr: 'إجادة جيدة للمتطلب السابق $p ($grade)',
              titleEn: 'Solid prerequisite $p ($grade)',
              impactPercent: 4,
              isPositive: true,
            ),
          );
        } else if (grade.isNotEmpty) {
          baseScore -= 6;
          factors.add(
            PredictionFactor(
              titleAr: 'تقدير متواضع في المتطلب $p ($grade) قد يترك فجوة',
              titleEn: 'Low prerequisite grade in $p ($grade) may leave gaps',
              impactPercent: 6,
              isPositive: false,
            ),
          );
        } else {
          baseScore -= 8;
          factors.add(
            PredictionFactor(
              titleAr: 'المتطلب السابق $p غير مسجل كـمُجتاز في ملفك',
              titleEn: 'Prerequisite $p is not recorded as passed',
              impactPercent: 8,
              isPositive: false,
            ),
          );
        }
      }
    } else {
      baseScore += 4;
      factors.add(
        const PredictionFactor(
          titleAr: 'مقرر تأسيسي بدون متطلبات سابقة معقدة',
          titleEn: 'Foundational course with no prerequisite chain',
          impactPercent: 4,
          isPositive: true,
        ),
      );
    }

    // 4. Current term load (approved + pending)
    final approvedCount = profile.approvedTermCourseCodes.length;
    final pendingCount = profile.pendingTermCourseCodes.length;
    if (profile.pendingTermCourseCodes.contains(courseCode)) {
      factors.add(
        const PredictionFactor(
          titleAr: 'المقرر ما زال قيد موافقة المرشد الأكاديمي (لم يُعتمد نهائياً)',
          titleEn: 'Course is still pending advisor approval',
          impactPercent: 2,
          isPositive: false,
        ),
      );
      baseScore -= 2;
    }
    if (approvedCount > 5) {
      baseScore -= 7;
      factors.add(
        PredictionFactor(
          titleAr: 'عبء دراسي مرتفع ($approvedCount مقررات معتمدة) يقلل ساعات التركيز',
          titleEn: 'Heavy load ($approvedCount approved courses) reduces focus time',
          impactPercent: 7,
          isPositive: false,
        ),
      );
    } else if (approvedCount > 0 && approvedCount <= 4) {
      baseScore += 4;
      factors.add(
        PredictionFactor(
          titleAr: 'عبء فصل متوازن ($approvedCount مقررات معتمدة)',
          titleEn: 'Balanced semester load ($approvedCount approved courses)',
          impactPercent: 4,
          isPositive: true,
        ),
      );
    }

    // 5. Weekly study hours input
    if (weeklyStudyHours >= 8) {
      baseScore += 8;
      factors.add(
        PredictionFactor(
          titleAr: 'تخصيص $weeklyStudyHours ساعات أسبوعياً للمادة يدعم التفوق',
          titleEn: '$weeklyStudyHours study hrs/week strongly supports mastery',
          impactPercent: 8,
          isPositive: true,
        ),
      );
    } else if (weeklyStudyHours <= 3) {
      baseScore -= 7;
      factors.add(
        PredictionFactor(
          titleAr: 'ساعات المذاكرة الأسبوعية ($weeklyStudyHours س) محدودة',
          titleEn: 'Low weekly study time ($weeklyStudyHours hrs)',
          impactPercent: 7,
          isPositive: false,
        ),
      );
    }

    // 6. Exam proximity from real schedule
    final exam = AnalyticsToolsHelper.upcomingExamForCourse(courseCode, now: now);
    final daysLeft = AnalyticsToolsHelper.daysUntilExam(exam, now: now);
    if (daysLeft != null) {
      if (daysLeft <= 5) {
        baseScore -= 4;
        factors.add(
          PredictionFactor(
            titleAr: 'الامتحان قريب جداً (خلال $daysLeft يوم) — الأولوية للمراجعة المركزة',
            titleEn: 'Exam is in $daysLeft days — prioritize focused review',
            impactPercent: 4,
            isPositive: false,
          ),
        );
      } else {
        factors.add(
          PredictionFactor(
            titleAr: 'موعد الامتحان بعد $daysLeft يوم — وقت كافٍ للتجهيز المنظم',
            titleEn: 'Exam is in $daysLeft days — ample time for structured prep',
            impactPercent: 3,
            isPositive: true,
          ),
        );
        baseScore += 3;
      }
    }

    // 7. Target grade difficulty adjustment
    final targetThreshold = switch (targetGrade) {
      'A+' => 90,
      'A' => 85,
      'B+' => 80,
      'B' => 75,
      'C+' => 70,
      _ => 65,
    };
    if (targetThreshold >= 85 && baseScore < 80) {
      baseScore -= 4;
    }

    final finalPercent = baseScore.clamp(25.0, 97.0).round();

    String predictedGrade;
    if (finalPercent >= 90) {
      predictedGrade = 'A+';
    } else if (finalPercent >= 85) {
      predictedGrade = 'A';
    } else if (finalPercent >= 80) {
      predictedGrade = 'B+';
    } else if (finalPercent >= 75) {
      predictedGrade = 'B';
    } else if (finalPercent >= 70) {
      predictedGrade = 'C+';
    } else if (finalPercent >= 60) {
      predictedGrade = 'C';
    } else {
      predictedGrade = 'D+';
    }

    final tips = <String>[];
    if (courseworkScoreOutOf50 == null) {
      tips.add(
        isArabic
            ? 'أدخل درجة أعمال السنة الحالية للحصول على تقدير أدق لفرص تحقيق $targetGrade.'
            : 'Enter your current coursework score for a sharper $targetGrade estimate.',
      );
    } else if (courseworkScoreOutOf50 < 32) {
      tips.add(
        isArabic
            ? 'أعمال السنة (${courseworkScoreOutOf50.toStringAsFixed(1)}/50) تحتاج تعويضاً فورياً في الامتحان النهائي.'
            : 'Coursework (${courseworkScoreOutOf50.toStringAsFixed(1)}/50) requires strong final exam recovery.',
      );
    }
    if (daysLeft != null && daysLeft <= 7) {
      tips.add(
        isArabic
            ? 'متبقي $daysLeft يوم على امتحان ${course.code}: ركز على حل نماذج سابقة وملخصات النقاط الأساسية.'
            : '$daysLeft days left before ${course.code} exam: focus on past papers and key summaries.',
      );
    } else {
      tips.add(
        isArabic
            ? 'حافظ على $weeklyStudyHours ساعات مذاكرة أسبوعياً لمقرر ${course.code} مع تلخيص كل محاضرة.'
            : 'Maintain $weeklyStudyHours weekly study hours for ${course.code} with per-lecture notes.',
      );
    }
    if (pendingCount > 0) {
      tips.add(
        isArabic
            ? 'لديك $pendingCount مقرر بانتظار اعتماد المرشد؛ تابع حالة التسجيل بانتظام.'
            : 'You have $pendingCount course(s) pending advisor approval; monitor registration status.',
      );
    } else {
      tips.add(
        isArabic
            ? 'الساعات المتبقية للتخرج ${profile.remainingCreditHours} ساعة من أصل ${profile.graduationCreditHours} — استثمر هذا المقرر لرفع المعدل.'
            : '${profile.remainingCreditHours} of ${profile.graduationCreditHours} credits remain — use this course to boost GPA.',
      );
    }

    final summaryAr =
        'مؤشر النجاح في ${course.code} (${course.nameAr}) هو $finalPercent% مقابل هدف $targetGrade، استناداً إلى معدل ${gpa.toStringAsFixed(2)} وساعات منجزة ${profile.completedCredits}/${profile.graduationCreditHours}.';
    final summaryEn =
        'Estimated success in ${course.code} (${course.nameEn}) is $finalPercent% toward target $targetGrade, based on GPA ${gpa.toStringAsFixed(2)} and ${profile.completedCredits}/${profile.graduationCreditHours} credits.';

    return CourseSuccessPrediction(
      courseCode: course.code,
      courseName: course.localizedName(isArabic),
      probabilityPercent: finalPercent,
      predictedGrade: predictedGrade,
      confidenceLevel: courseworkScoreOutOf50 != null && passed.isNotEmpty
          ? '91%'
          : '76%',
      factors: factors,
      strategicTips: tips,
      summaryAr: summaryAr,
      summaryEn: summaryEn,
    );
  }
}
