import '../../onboarding/data/academix_courses_catalog.dart';
import '../../onboarding/data/models/academic_course.dart';
import '../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class PredictionFactor {
  final String titleAr;
  final String titleEn;
  final double impactPercent; // e.g. +15 or -10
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
  final int probabilityPercent; // 0 - 100
  final String predictedGrade; // 'A', 'B+', 'B', 'C+', 'C'
  final String confidenceLevel; // 'High (94%)', 'Medium (82%)'
  final List<PredictionFactor> factors;
  final List<String> strategicTips;

  const CourseSuccessPrediction({
    required this.courseCode,
    required this.courseName,
    required this.probabilityPercent,
    required this.predictedGrade,
    required this.confidenceLevel,
    required this.factors,
    required this.strategicTips,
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
  }) {
    final course = AcademixCoursesCatalog.allCourses.firstWhere(
      (c) => c.code == courseCode,
      orElse: () => AcademicCourse(
        code: courseCode,
        nameEn: courseCode,
        nameAr: courseCode,
        credits: 3,
        category: 'College',
      ),
    );

    double baseScore = 65.0; // Baseline median
    final gpa = profile.cumulativeGpa;
    final passed = profile.passedCoursesWithGrades;
    final factors = <PredictionFactor>[];

    // Factor 1: Cumulative GPA impact
    if (gpa >= 3.5) {
      baseScore += 18;
      factors.add(
        const PredictionFactor(
          titleAr: 'معدل تراكمي متميز (امتياز) يعزز احتمالية التفوق',
          titleEn: 'High cumulative GPA strongly correlates with mastery',
          impactPercent: 18,
          isPositive: true,
        ),
      );
    } else if (gpa >= 3.0) {
      baseScore += 12;
      factors.add(
        const PredictionFactor(
          titleAr: 'معدل تراكمي جيد جداً يثبت استقرار الأداء الأكاديمي',
          titleEn: 'Very good GPA indicates steady academic consistency',
          impactPercent: 12,
          isPositive: true,
        ),
      );
    } else if (gpa >= 2.0) {
      baseScore += 4;
      factors.add(
        const PredictionFactor(
          titleAr: 'معدل تراكمي متوسط يتطلب تركيزاً إضافياً في أعمال السنة',
          titleEn: 'Average GPA requires extra coursework effort',
          impactPercent: 4,
          isPositive: true,
        ),
      );
    } else {
      baseScore -= 12;
      factors.add(
        const PredictionFactor(
          titleAr: 'انخفاض المعدل التراكمي يمثل عامل مخاطرة يستلزم الدعم الأكاديمي',
          titleEn: 'Low GPA flags risk factor requiring early tutoring',
          impactPercent: 12,
          isPositive: false,
        ),
      );
    }

    // Factor 2: Prerequisites mastery
    final prereqs = course.prerequisites;
    if (prereqs.isNotEmpty) {
      bool allHigh = true;
      for (final p in prereqs) {
        final grade = passed[p]?.toUpperCase() ?? '';
        if (grade.startsWith('A')) {
          baseScore += 10;
          factors.add(
            PredictionFactor(
              titleAr: 'تفوق ممتاز في المقرر المتطلب السابق ($p بتقدير $grade)',
              titleEn: 'Outstanding foundation in prerequisite ($p with $grade)',
              impactPercent: 10,
              isPositive: true,
            ),
          );
        } else if (grade.startsWith('B')) {
          baseScore += 6;
          factors.add(
            PredictionFactor(
              titleAr: 'إجادة جيدة للمقرر المتطلب السابق ($p بتقدير $grade)',
              titleEn: 'Solid foundation in prerequisite ($p with $grade)',
              impactPercent: 6,
              isPositive: true,
            ),
          );
        } else if (grade.isNotEmpty) {
          allHigh = false;
          baseScore -= 6;
          factors.add(
            PredictionFactor(
              titleAr: 'تقدير متواضع في المتطلب السابق ($p) قد يشكل فجوة مفاهيمية',
              titleEn: 'Moderate score in prerequisite ($p) hints at conceptual gaps',
              impactPercent: 6,
              isPositive: false,
            ),
          );
        }
      }
      if (allHigh && prereqs.length == 1) {
        baseScore += 3;
      }
    } else {
      baseScore += 5;
      factors.add(
        const PredictionFactor(
          titleAr: 'مقرر تأسيسي مفتوح لا يعتمد على متطلبات معقدة سابقة',
          titleEn: 'Foundational course with no prerequisite complexity',
          impactPercent: 5,
          isPositive: true,
        ),
      );
    }

    // Factor 3: Current term load intensity
    final loadCount = profile.approvedTermCourseCodes.length;
    if (loadCount > 5) {
      baseScore -= 8;
      factors.add(
        PredictionFactor(
          titleAr: 'عبء دراسي مرتفع ($loadCount مقررات) يضغط على وقت المذاكرة',
          titleEn: 'High course load ($loadCount courses) divides focus time',
          impactPercent: 8,
          isPositive: false,
        ),
      );
    } else if (loadCount <= 4 && loadCount > 0) {
      baseScore += 5;
      factors.add(
        const PredictionFactor(
          titleAr: 'توزيع متوازن ومثالي لساعات الفصل الدراسي',
          titleEn: 'Balanced semester load allows dedicated focus',
          impactPercent: 5,
          isPositive: true,
        ),
      );
    }

    final finalPercent = baseScore.clamp(35.0, 96.0).round();

    String predictedGrade;
    if (finalPercent >= 88) {
      predictedGrade = 'A';
    } else if (finalPercent >= 80) {
      predictedGrade = 'B+';
    } else if (finalPercent >= 72) {
      predictedGrade = 'B';
    } else if (finalPercent >= 60) {
      predictedGrade = 'C+';
    } else {
      predictedGrade = 'C';
    }

    final tips = isArabic
        ? [
            'احرص على تسليم التكليفات العملية في موعدها لحصد 100% من أعمال السنة.',
            'راجع ملخصات المحاضرات الأسبوعية أولاً بأول ولا تؤجل للميدتيرم.',
            'استعن بمفكك المشروعات الذكي في الـ Copilot لتقسيم متطلبات المقرر.',
          ]
        : [
            'Submit lab assignments on time to secure 100% of coursework marks.',
            'Review lecture key concepts weekly before midterm exam dates.',
            'Leverage Copilot assignment breakdown for complex milestones.',
          ];

    return CourseSuccessPrediction(
      courseCode: course.code,
      courseName: course.localizedName(isArabic),
      probabilityPercent: finalPercent,
      predictedGrade: predictedGrade,
      confidenceLevel: finalPercent > 80 ? '94%' : '86%',
      factors: factors,
      strategicTips: tips,
    );
  }
}
