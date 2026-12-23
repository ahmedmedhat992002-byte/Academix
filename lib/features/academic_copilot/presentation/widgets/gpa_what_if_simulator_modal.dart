import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class GpaWhatIfSimulatorModal extends StatefulWidget {
  const GpaWhatIfSimulatorModal({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const GpaWhatIfSimulatorModal(),
    );
  }

  @override
  State<GpaWhatIfSimulatorModal> createState() => _GpaWhatIfSimulatorModalState();
}

class _GpaWhatIfSimulatorModalState extends State<GpaWhatIfSimulatorModal> {
  final Map<String, String> _simulatedGrades = {};

  final List<String> _gradeOptions = ['A+', 'A', 'B+', 'B', 'C+', 'C', 'D+', 'D', 'F'];

  double _getGradePoint(String grade) {
    switch (grade) {
      case 'A+':
        return 4.0;
      case 'A':
        return 3.7;
      case 'B+':
        return 3.3;
      case 'B':
        return 3.0;
      case 'C+':
        return 2.7;
      case 'C':
        return 2.4;
      case 'D+':
        return 2.2;
      case 'D':
        return 2.0;
      case 'F':
      default:
        return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return BlocBuilder<AcademicProfileCubit, AcademicProfileState>(
      builder: (context, profileState) {
        final currentGpa = profileState.cumulativeGpa;

        // Current enrolled courses
        final enrolledCourses = profileState.approvedTermCourseCodes.map((code) {
          return AcademixCoursesCatalog.allCourses.firstWhere(
            (c) => c.code == code,
            orElse: () => AcademicCourse(
              code: code,
              nameEn: code,
              nameAr: code,
              credits: 3,
              category: 'Major',
            ),
          );
        }).toList();

        // Initialize simulation defaults if empty
        if (_simulatedGrades.isEmpty && enrolledCourses.isNotEmpty) {
          for (final c in enrolledCourses) {
            _simulatedGrades[c.code] = 'A';
          }
        }

        // Calculate simulated semester and cumulative GPA
        double previousTotalPoints = 0.0;
        int previousAttemptedCredits = 0;

        for (final entry in profileState.passedCoursesWithGrades.entries) {
          final course = AcademixCoursesCatalog.allCourses.firstWhere(
            (c) => c.code == entry.key,
            orElse: () => AcademicCourse(
              code: entry.key,
              nameEn: entry.key,
              nameAr: entry.key,
              credits: 3,
              category: 'Major',
            ),
          );
          previousTotalPoints += _getGradePoint(entry.value) * course.credits;
          previousAttemptedCredits += course.credits;
        }

        double termPoints = 0.0;
        int termCredits = 0;

        for (final c in enrolledCourses) {
          final grade = _simulatedGrades[c.code] ?? 'B+';
          termPoints += _getGradePoint(grade) * c.credits;
          termCredits += c.credits;
        }

        final double simulatedTermGpa = termCredits > 0 ? (termPoints / termCredits) : 0.0;

        final int totalProjectedCredits = previousAttemptedCredits + termCredits;
        final double simulatedCgpa = totalProjectedCredits > 0
            ? ((previousTotalPoints + termPoints) / totalProjectedCredits)
            : (termCredits > 0 ? simulatedTermGpa : currentGpa);

        final double delta = simulatedCgpa - currentGpa;
        final standing = PassedCourseRecord.standingFromGpa(simulatedCgpa, isArabic);

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
          ),
          padding: EdgeInsets.only(
            top: 16,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Title Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryRoyalBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.calculate_rounded, color: AppColors.primaryRoyalBlue, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'محاكي المعدل التراكمي (What-If GPA)' : 'What-If GPA Simulator',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                        ),
                        Text(
                          isArabic
                              ? 'توقع معدلك القادم بتعديل درجات مقررات هذا الفصل'
                              : 'Simulate your target CGPA by forecasting term grades',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // GPA Prediction Live Board
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F2B48), Color(0xFF1E3A8A)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E3A8A).withValues(alpha: 0.25),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildGpaColumn(
                                  label: isArabic ? 'المعدل الحالي' : 'Current CGPA',
                                  value: currentGpa.toStringAsFixed(2),
                                  color: Colors.white70,
                                ),
                                Container(width: 1, height: 40, color: Colors.white24),
                                _buildGpaColumn(
                                  label: isArabic ? 'المعدل الفصلي المتوقع' : 'Term Projected',
                                  value: simulatedTermGpa.toStringAsFixed(2),
                                  color: Colors.amberAccent,
                                ),
                                Container(width: 1, height: 40, color: Colors.white24),
                                _buildGpaColumn(
                                  label: isArabic ? 'التراكمي الجديد' : 'Simulated CGPA',
                                  value: simulatedCgpa.toStringAsFixed(2),
                                  color: const Color(0xFF4ADE80),
                                  isHighlighted: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    delta >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                                    size: 16,
                                    color: delta >= 0 ? const Color(0xFF4ADE80) : Colors.orangeAccent,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(2)} • $standing',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section Title
                      Text(
                        isArabic ? 'مواد الفصل الدراسي المسجلة حالياً:' : 'Current Enrolled Courses:',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textMain),
                      ),
                      const SizedBox(height: 10),

                      if (enrolledCourses.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Center(
                            child: Text(
                              isArabic
                                  ? 'لم تسجل مقررات لهذا الفصل حتى الآن. توجه إلى ضبط الحساب لاختيار مقرراتك.'
                                  : 'No enrolled courses for this term yet. Setup your courses in Academic Setup.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                            ),
                          ),
                        )
                      else
                        ...enrolledCourses.map((c) {
                          final currentSelectedGrade = _simulatedGrades[c.code] ?? 'A';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.scaffoldBackground,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryRoyalBlue.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    c.code,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11.5,
                                      color: AppColors.primaryRoyalBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.localizedName(isArabic),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        '${c.credits} ${isArabic ? "ساعات معتمدة" : "Credits"}',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                DropdownButton<String>(
                                  value: currentSelectedGrade,
                                  underline: const SizedBox(),
                                  dropdownColor: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  items: _gradeOptions.map((g) {
                                    return DropdownMenuItem<String>(
                                      value: g,
                                      child: Text(
                                        g,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: g == 'F' ? AppColors.destructiveRed : AppColors.primaryNavyDeep,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (newGrade) {
                                    if (newGrade != null) {
                                      setState(() {
                                        _simulatedGrades[c.code] = newGrade;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(isArabic ? 'إعادة ضبط التقديرات الافتراضية' : 'Reset All to A'),
                  onPressed: () {
                    setState(() {
                      for (final c in enrolledCourses) {
                        _simulatedGrades[c.code] = 'A';
                      }
                    });
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGpaColumn({
    required String label,
    required String value,
    required Color color,
    bool isHighlighted = false,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: isHighlighted ? 22 : 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
