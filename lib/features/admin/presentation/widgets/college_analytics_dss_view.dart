import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';

class ChallengingCourseStat {
  final String code;
  final String nameAr;
  final String nameEn;
  final int failureRiskPercent;
  final int enrolledCount;
  final String mainChallengeAr;
  final String mainChallengeEn;

  const ChallengingCourseStat({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.failureRiskPercent,
    required this.enrolledCount,
    required this.mainChallengeAr,
    required this.mainChallengeEn,
  });
}

class CollegeAnalyticsDssView extends StatelessWidget {
  final List<Map<String, dynamic>> students;

  const CollegeAnalyticsDssView({super.key, required this.students});

  List<ChallengingCourseStat> _computeLiveChallengingCourses() {
    final Map<String, int> enrolledCounts = {};
    final Map<String, int> atRiskCounts = {};
    final Map<String, int> lowAttendanceCounts = {};

    for (final st in students) {
      final gpa = (st['gpa'] as num?)?.toDouble() ?? 0.0;
      final hasWarning = st['warning'] == true || (gpa > 0.0 && gpa < 2.0);
      final enrolledCodes = <String>{
        ...((st['courses'] as List<dynamic>?)?.map((e) => e.toString()) ?? []),
      };

      final attendanceList =
          List<Map<String, dynamic>>.from(st['courseAttendance'] ?? []);
      final lowAttCodes = <String>{};
      for (final row in attendanceList) {
        final code = (row['course'] ?? '').toString();
        if (code.isEmpty) continue;
        enrolledCodes.add(code);
        final held = (row['held'] as num?)?.toInt() ?? 0;
        final att = (row['attended'] as num?)?.toInt() ?? 0;
        if (held > 0 && (att / held) < 0.75) {
          lowAttCodes.add(code);
        }
      }

      for (final code in enrolledCodes) {
        enrolledCounts[code] = (enrolledCounts[code] ?? 0) + 1;
        final isLowAtt = lowAttCodes.contains(code);
        if (isLowAtt) {
          lowAttendanceCounts[code] = (lowAttendanceCounts[code] ?? 0) + 1;
        }
        if (hasWarning || isLowAtt) {
          atRiskCounts[code] = (atRiskCounts[code] ?? 0) + 1;
        }
      }
    }

    final stats = <ChallengingCourseStat>[];
    for (final entry in enrolledCounts.entries) {
      final code = entry.key;
      final enrolled = entry.value;
      if (enrolled == 0) continue;
      final risks = atRiskCounts[code] ?? 0;
      final lowAtt = lowAttendanceCounts[code] ?? 0;
      final riskPercent = ((risks / enrolled) * 100).round().clamp(0, 100);

      final course = AcademixCoursesCatalog.allCourses.firstWhere(
        (c) => c.code == code,
        orElse: () => AcademicCourse(
          code: code,
          nameEn: code,
          nameAr: code,
          credits: 3,
          category: 'Major',
        ),
      );

      final challengeAr = lowAtt > 0
          ? 'رُصد انخفاض حضور دون 75% لـ $lowAtt من أصل $enrolled طالب مسجل'
          : (risks > 0
              ? 'نسبة طلاب دون الحد الأكاديمي أو بإنذار: $risks من أصل $enrolled طالب'
              : 'مؤشر استقرار طبيعي لجميع الطلاب المسجلين ($enrolled طالب)');
      final challengeEn = lowAtt > 0
          ? 'Attendance below 75% recorded for $lowAtt of $enrolled enrolled students'
          : (risks > 0
              ? '$risks of $enrolled enrolled students currently under warning / GPA < 2.0'
              : 'Healthy standing across all $enrolled enrolled students');

      stats.add(
        ChallengingCourseStat(
          code: code,
          nameAr: course.nameAr,
          nameEn: course.nameEn,
          failureRiskPercent: riskPercent,
          enrolledCount: enrolled,
          mainChallengeAr: challengeAr,
          mainChallengeEn: challengeEn,
        ),
      );
    }

    stats.sort((a, b) {
      final riskCmp = b.failureRiskPercent.compareTo(a.failureRiskPercent);
      if (riskCmp != 0) return riskCmp;
      return b.enrolledCount.compareTo(a.enrolledCount);
    });

    return stats.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final ar = s.isArabic;

    final totalStudents = students.length;
    final probationCount = students.where((st) {
      final gpa = (st['gpa'] as num?)?.toDouble() ?? 0.0;
      return gpa > 0.0 && gpa < 2.0;
    }).length;
    final honorCount = students.where((st) {
      final gpa = (st['gpa'] as num?)?.toDouble() ?? 0.0;
      return gpa >= 3.4;
    }).length;

    final double avgGpa = students.isNotEmpty
        ? (students.fold<double>(
                0.0,
                (acc, st) =>
                    acc + ((st['gpa'] as num?)?.toDouble() ?? 0.0)) /
            students.length)
        : 0.0;

    final String retentionRate = students.isNotEmpty
        ? '${(((students.length - probationCount) / students.length) * 100).toStringAsFixed(1)}%'
        : '—';

    final liveChallengingCourses = _computeLiveChallengingCourses();
    final topCourse = liveChallengingCourses.isNotEmpty
        ? liveChallengingCourses.first
        : null;

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      children: [
        // Header Banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      ar
                          ? 'نظام دعم اتخاذ القرار الأكاديمي (DSS Analytics)'
                          : 'Academic Decision Support System (DSS)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      ar ? '$totalStudents طالب مسجل' : '$totalStudents Enrolled',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                ar
                    ? 'رصد حي لمؤشرات الأداء، المقررات المسجلة، وتوزيع درجات الطلاب المحسوبة تلقائياً من قاعدة البيانات.'
                    : 'Live college-wide indicators, enrolled course risks, and standing computed directly from the student database.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4 KPI Summary Cards
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                title: ar ? 'متوسط معدل الكلية' : 'Faculty Avg GPA',
                value: students.isNotEmpty ? avgGpa.toStringAsFixed(2) : '—',
                icon: Icons.trending_up_rounded,
                color: AppColors.primaryRoyalBlue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiTile(
                title: ar ? 'طلاب لوحة الشرف (Honor)' : 'Honor Students',
                value: ar ? '$honorCount طالب' : '$honorCount',
                icon: Icons.workspace_premium_rounded,
                color: AppColors.emeraldGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildKpiTile(
                title: ar ? 'حالات الإنذار الأكاديمي' : 'Academic Probation',
                value: ar ? '$probationCount طالب' : '$probationCount',
                icon: Icons.warning_amber_rounded,
                color: probationCount > 0
                    ? AppColors.destructiveRed
                    : AppColors.emeraldGreen,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiTile(
                title: ar ? 'نسبة الاستمرار والنجاح' : 'Retention Rate',
                value: retentionRate,
                icon: Icons.verified_user_outlined,
                color: const Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Top Challenging Courses Section
        Text(
          ar
              ? 'تحليل المقررات المسجلة ونسب التعثر (Live Course Risk):'
              : 'Live Enrolled Courses Risk Analysis:',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          ar
              ? 'حصر تلقائي للمقررات استناداً لعدد الطلاب المسجلين الفعليين وحالات الحضور والإنذار.'
              : 'Aggregated directly from real enrolled students, attendance records, and academic standings.',
          style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: 12),

        if (liveChallengingCourses.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.analytics_outlined, color: AppColors.textMuted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ar
                        ? 'لا توجد مقررات مسجلة أو سجلات تعثر مرصودة بعد. ستظهر المؤشرات تلقائياً بمجرد تسجيل الطلاب للمقررات.'
                        : 'No enrolled courses or risk records yet. Course metrics will populate dynamically as students enroll.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          )
        else
          ...liveChallengingCourses.map((c) {
            final isHighRisk = c.failureRiskPercent >= 20;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isHighRisk
                      ? const Color(0xFFFECACA)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isHighRisk
                                    ? const Color(0xFFFEE2E2)
                                    : const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                c.code,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isHighRisk
                                      ? AppColors.destructiveRed
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                ar ? c.nameAr : c.nameEn,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        ar
                            ? 'خطر التعثر: ${c.failureRiskPercent}%'
                            : 'Risk: ${c.failureRiskPercent}%',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: isHighRisk
                              ? AppColors.destructiveRed
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (c.failureRiskPercent / 100).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: AppColors.surfaceSecondary,
                      color: isHighRisk
                          ? AppColors.destructiveRed
                          : AppColors.warningAmber,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ar ? c.mainChallengeAr : c.mainChallengeEn,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 16),

        // Dynamic Recommended College Interventions
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.psychology_alt_rounded,
                    color: AppColors.emeraldGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ar
                          ? 'توصيات نظام دعم اتخاذ القرار (DSS Recommendations):'
                          : 'DSS Strategic Interventions for Faculty:',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _buildDynamicRecommendation(
                  ar: ar,
                  totalStudents: totalStudents,
                  probationCount: probationCount,
                  topCourse: topCourse,
                ),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF166534),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _buildDynamicRecommendation({
    required bool ar,
    required int totalStudents,
    required int probationCount,
    required ChallengingCourseStat? topCourse,
  }) {
    if (totalStudents == 0) {
      return ar
          ? '• النظام جاهز للرصد التلقائي: فور بدء تسجيل الطلاب للمقررات ستظهر توصيات التدخل الأكاديمي المخصصة هنا.'
          : '• DSS engine ready: tailored faculty intervention guidance will update automatically once students enroll.';
    }

    final lines = <String>[];
    if (topCourse != null && topCourse.failureRiskPercent > 0) {
      lines.add(
        ar
            ? '1. متابعة مقرر ${topCourse.code} (${topCourse.nameAr}) حيث يسجل أعلى نسبة خطر (${topCourse.failureRiskPercent}% بين ${topCourse.enrolledCount} طالب).'
            : '1. Prioritize support for ${topCourse.code} (${topCourse.nameEn}), currently showing ${topCourse.failureRiskPercent}% risk across ${topCourse.enrolledCount} enrolled students.',
      );
    } else {
      lines.add(
        ar
            ? '1. جميع المقررات المسجلة حالياً ضمن النطاق الآمن دون مؤشرات تعثر مرتفعة.'
            : '1. All currently enrolled courses are within safe academic thresholds.',
      );
    }

    if (probationCount > 0) {
      lines.add(
        ar
            ? '2. متابعة $probationCount حالة تحت الإنذار الأكاديمي وتطبيق حد الـ 12 ساعة معتمدة حسب اللائحة.'
            : '2. Schedule advising follow-ups for $probationCount probation student(s) and enforce the 12-credit cap.',
      );
    } else {
      lines.add(
        ar
            ? '2. لا توجد حالات إنذار أكاديمي حالياً بين الـ $totalStudents طالب المسجلين.'
            : '2. Zero students currently under academic probation across $totalStudents enrolled records.',
      );
    }

    return lines.join('\n');
  }

  Widget _buildKpiTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
