import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/transcript_pdf_service.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class OfficialTranscriptViewerModal extends StatelessWidget {
  final AcademicProfileState profileState;

  const OfficialTranscriptViewerModal({
    super.key,
    required this.profileState,
  });

  static void show(BuildContext context, AcademicProfileState profileState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => OfficialTranscriptViewerModal(profileState: profileState),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final cgpa = profileState.cumulativeGpa;
    final standing = PassedCourseRecord.standingFromGpa(cgpa, isArabic);
    final validationCode = 'ACADEMIX-${profileState.studentId.isNotEmpty ? profileState.studentId : "2026"}-SUMMARY';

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
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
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

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryRoyalBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primaryRoyalBlue, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'ملخص السجل الأكاديمي' : 'Academic Record Summary',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    ),
                    Text(
                      isArabic ? 'مبني على المقررات والدرجات المدخلة' : 'Based on student-entered courses and grades',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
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
                  // Transcript Document Preview Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.scaffoldBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // University Banner in Card
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic ? 'منصة أكادمكس (Academix)' : 'Academix',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: AppColors.primaryNavyDeep),
                                ),
                                Text(
                                  isArabic ? 'كلية الدراسات التجارية ونظم المعلومات' : 'Faculty of Business Studies',
                                  style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Text(
                                isArabic ? 'نسخة شخصية' : 'Personal copy',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),

                        // Student Metadata Grid
                        _buildMetaRow(isArabic ? 'اسم الطالب:' : 'Name:', profileState.studentName.isNotEmpty ? profileState.studentName : '—'),
                        const SizedBox(height: 6),
                        _buildMetaRow(isArabic ? 'رقم القيد:' : 'Student ID:', profileState.studentId.isNotEmpty ? profileState.studentId : '—'),
                        const SizedBox(height: 6),
                        _buildMetaRow(isArabic ? 'البرنامج الأكاديمي:' : 'Program:', profileState.degreeProgram),
                        const SizedBox(height: 6),
                        _buildMetaRow(isArabic ? 'التخصص الرئيسي/الفرعي:' : 'Major / Minor:', '${profileState.majorDepartment} / ${profileState.minorDepartment}'),
                        const SizedBox(height: 14),

                        // Highlight Banner
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryNavyDeep,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildMetricItem(isArabic ? 'المعدل التراكمي' : 'CGPA', cgpa.toStringAsFixed(2), Colors.amberAccent),
                              Container(width: 1, height: 30, color: Colors.white24),
                              _buildMetricItem(isArabic ? 'الساعات المعتمدة' : 'Credits', '${profileState.completedCredits} Cr', Colors.white),
                              Container(width: 1, height: 30, color: Colors.white24),
                              _buildMetricItem(isArabic ? 'التقدير العام' : 'Standing', standing, const Color(0xFF4ADE80)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Courses table preview
                        Text(
                          isArabic ? 'المقررات المجتازة المسجلة بالسجل:' : 'Passed Recorded Courses:',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.textMain),
                        ),
                        const SizedBox(height: 8),

                        if (profileState.passedCoursesWithGrades.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Center(
                              child: Text(
                                isArabic
                                    ? 'سجل المواد السابقة فارغ حالياً. المقررات المسجلة في الضبط الأكاديمي ستظهر هنا تلقائياً.'
                                    : 'Transcript is fresh. Courses configured in Academic Setup will be rendered here.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                              ),
                            ),
                          )
                        else
                          ...profileState.passedCoursesWithGrades.entries.take(6).map((e) {
                            final course = AcademixCoursesCatalog.allCourses.firstWhere(
                              (c) => c.code == e.key,
                              orElse: () => AcademicCourse(
                                code: e.key,
                                nameEn: e.key,
                                nameAr: e.key,
                                credits: 3,
                                category: 'Major',
                              ),
                            );
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Text(course.code, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.primaryRoyalBlue)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      course.localizedName(isArabic),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: e.value == 'F' ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      e.value,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                        color: e.value == 'F' ? AppColors.destructiveRed : const Color(0xFF166534),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                        const SizedBox(height: 14),
                        // Verification footer
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.verified_user_rounded, color: AppColors.accentTeal, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '$validationCode • ${isArabic ? "مرجع محلي" : "Local reference"}',
                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMain),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Print & Download PDF Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryRoyalBlue,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.print_rounded, color: Colors.white, size: 20),
              label: Text(
                isArabic ? 'طباعة وتصدير كشف الدرجات (PDF) 📄' : 'Print & Export Transcript (PDF) 📄',
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
              ),
              onPressed: () async {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isArabic ? 'جاري تجهيز وتوليد ملف الـ PDF...' : 'Preparing summary PDF transcript...',
                    ),
                    backgroundColor: AppColors.primaryNavyDeep,
                    duration: const Duration(seconds: 1),
                  ),
                );
                await TranscriptPdfService.instance.printOrShareTranscript(
                  profileState: profileState,
                  isArabic: isArabic,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMain),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white70)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}

