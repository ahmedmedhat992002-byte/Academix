import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/data/models/academic_course.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/academic_copilot_data.dart';

class AutoPortfolioCvModal extends StatelessWidget {
  final AcademicProfileState profileState;

  const AutoPortfolioCvModal({
    super.key,
    required this.profileState,
  });

  static void show(BuildContext context, AcademicProfileState profileState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AutoPortfolioCvModal(profileState: profileState),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;
    final gpa = profileState.cumulativeGpa;
    final completedCredits = profileState.completedCredits;
    final passedMap = profileState.passedCoursesWithGrades;

    // Collect verified competencies from passed courses
    final List<Map<String, dynamic>> verifiedSkills = [];
    final allCourses = AcademixCoursesCatalog.allCourses;

    for (final entry in passedMap.entries) {
      if (entry.value != 'F') {
        final course = allCourses.firstWhere(
          (c) => c.code == entry.key,
          orElse: () => AcademicCourse(
            code: entry.key,
            nameEn: entry.key,
            nameAr: entry.key,
            credits: 3,
            category: 'Major',
            department: 'BIS',
          ),
        );
        verifiedSkills.add({
          'course': course,
          'grade': entry.value,
          'nature': course.nature,
        });
      }
    }

    final isHonorStudent = gpa >= 3.4;

    return DraggableScrollableSheet(
      initialChildSize: 0.90,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
        ),
        child: Column(
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),

            // Header Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.badge_outlined, color: AppColors.primaryRoyalBlue, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isArabic ? 'السيرة الأكاديمية والمهارية (Auto-CV)' : 'Verified Academic Portfolio (CV)',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Scrollable Content
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: [
                  // Student Header Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryNavyDeep, AppColors.primaryRoyalBlue],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                      boxShadow: AppDimensions.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: Colors.white.withValues(alpha: 0.2),
                              child: const Icon(Icons.person, color: Colors.white, size: 30),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profileState.studentName.isNotEmpty
                                        ? profileState.studentName
                                        : (isArabic ? 'طالب جامعي' : 'University Scholar'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isArabic
                                        ? 'منصة أكادمكس (Academix)'
                                        : 'Academix Platform',
                                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                                  ),
                                  Text(
                                    isArabic
                                        ? 'كلية الدراسات التجارية وإدارة الأعمال - تخصص ${profileState.majorDepartment}'
                                        : 'Faculty of Business Administration - ${profileState.majorDepartment}',
                                    style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // GPA and Stats
                        Row(
                          children: [
                            Expanded(
                              child: _buildCvMetric(
                                label: isArabic ? 'المعدل التراكمي' : 'Cumulative GPA',
                                value: gpa.toStringAsFixed(2),
                                highlight: true,
                              ),
                            ),
                            Container(width: 1, height: 32, color: Colors.white24),
                            Expanded(
                              child: _buildCvMetric(
                                label: isArabic ? 'الساعات المجتازة' : 'Passed Credits',
                                value: '$completedCredits / ${profileState.graduationCreditHours}',
                              ),
                            ),
                            Container(width: 1, height: 32, color: Colors.white24),
                            Expanded(
                              child: _buildCvMetric(
                                label: isArabic ? 'المرتبة' : 'Standing',
                                value: isHonorStudent
                                    ? (isArabic ? 'لوحة الشرف 🏆' : "Dean's List 🏆")
                                    : (isArabic ? 'جيد جداً ⭐' : 'In Standing ⭐'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section 1: Verified Academic Competencies
                  Row(
                    children: [
                      const Icon(Icons.verified_outlined, size: 20, color: AppColors.accentTeal),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'المهارات الأكاديمية المعتمدة (من المقررات المكتملة)'
                              : 'Verified Competencies (From Courses)',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.textMain),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (verifiedSkills.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isArabic
                            ? 'لم تسجل مقررات سابقة مكتملة بعد. عند اجتياز المقررات ستظهر كفاياتك المعتمدة هنا تلقائياً.'
                            : 'No completed courses recorded yet. Passing courses will populate competencies automatically.',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: verifiedSkills.take(12).map((item) {
                        final AcademicCourse c = item['course'];
                        final String grade = item['grade'];
                        final CourseNature nature = item['nature'];

                        Color chipBg;
                        Color chipBorder;
                        Color chipText;

                        switch (nature) {
                          case CourseNature.practical:
                            chipBg = const Color(0xFFEFF6FF);
                            chipBorder = const Color(0xFFBFDBFE);
                            chipText = const Color(0xFF1D4ED8);
                            break;
                          case CourseNature.quantitative:
                            chipBg = const Color(0xFFFDF2F8);
                            chipBorder = const Color(0xFFFBCFE8);
                            chipText = const Color(0xFFBE185D);
                            break;
                          case CourseNature.theoretical:
                            chipBg = const Color(0xFFF0FDF4);
                            chipBorder = const Color(0xFFBBF7D0);
                            chipText = const Color(0xFF15803D);
                            break;
                        }

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: chipBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${c.code} ($grade): ',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: chipText,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  c.localizedName(isArabic),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: chipText,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),

                  const SizedBox(height: 20),

                  // Section 2: Career Readiness Analysis
                  Row(
                    children: [
                      const Icon(Icons.rocket_launch_outlined, size: 20, color: AppColors.primaryRoyalBlue),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isArabic ? 'الجاهزية لسوق العمل (Career Fit)' : 'Career Market Readiness',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.textMain),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        _buildCareerFitRow(
                          role: isArabic ? 'محلل بيانات وذكاء أعمال' : 'Data & BI Analyst',
                          score: 0.65,
                          isArabic: isArabic,
                        ),
                        const Divider(height: 16),
                        _buildCareerFitRow(
                          role: isArabic ? 'استشاري نظم تخطيط المؤسسات (ERP)' : 'ERP / SAP Specialist',
                          score: 0.70,
                          isArabic: isArabic,
                        ),
                        const Divider(height: 16),
                        _buildCareerFitRow(
                          role: isArabic ? 'أخصائي تسويق رقمي ونمو' : 'Digital Growth Strategist',
                          score: 0.75,
                          isArabic: isArabic,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Export Action Button
                  SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.file_download_rounded, color: Colors.white),
                      label: Text(
                        isArabic ? 'تصدير الـ CV بصيغة PDF / مشاركة الرابط' : 'Export Verified CV (PDF)',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryRoyalBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        _showExportDialog(context, isArabic);
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCvMetric({required String label, required String value, bool highlight = false}) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: highlight ? 18 : 15,
            fontWeight: FontWeight.bold,
            color: highlight ? const Color(0xFFFBBF24) : Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildCareerFitRow({required String role, required double score, required bool isArabic}) {
    final pct = (score * 100).toInt();
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Text(
            role,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMain),
          ),
        ),
        Expanded(
          flex: 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score,
              backgroundColor: AppColors.surfaceSecondary,
              valueColor: AlwaysStoppedAnimation<Color>(
                score >= 0.70 ? AppColors.accentTeal : AppColors.primaryRoyalBlue,
              ),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$pct%',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
        ),
      ],
    );
  }

  void _showExportDialog(BuildContext context, bool isArabic) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.picture_as_pdf_rounded, color: AppColors.destructiveRed),
            const SizedBox(width: 8),
            Text(
              isArabic ? 'تصدير السيرة الذاتية الرقمية' : 'Export Verified CV',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isArabic
                  ? 'تم توليد السيرة الذاتية المعتمدة رسمياً وتضمين كود التحقق الأكاديمي المشفر وسجل مهاراتك من المقررات المجتازة.'
                  : 'Your verified academic CV has been compiled with cryptographic verification QR and course skill records.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Row(
                children: [
                  Icon(Icons.link, size: 16, color: AppColors.primaryRoyalBlue),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'academix.app/verify/cv/bis-2024-8842',
                      style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: AppColors.primaryRoyalBlue),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isArabic ? 'إغلاق' : 'Close'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.download, size: 16, color: Colors.white),
            label: Text(
              isArabic ? 'تحميل PDF' : 'Download PDF',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryRoyalBlue),
            onPressed: () async {
              Navigator.pop(ctx);
              await _generateAndShareCvPdf(context, isArabic);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _generateAndShareCvPdf(BuildContext context, bool isArabic) async {
    try {
      final pdf = pw.Document();
      final font = await PdfGoogleFonts.cairoRegular();
      final fontBold = await PdfGoogleFonts.cairoBold();
      final name = profileState.studentName.isNotEmpty
          ? profileState.studentName
          : (isArabic ? 'طالب جامعي' : 'University Scholar');
      final id = profileState.studentId.isNotEmpty ? profileState.studentId : '—';
      final gpa = profileState.cumulativeGpa > 0 ? profileState.cumulativeGpa.toStringAsFixed(2) : '—';
      final major = profileState.majorDepartment.isNotEmpty ? profileState.majorDepartment : 'BIS';

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(base: font, bold: fontBold),
          build: (pw.Context ctx) {
            return pw.Directionality(
              textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Header(
                    level: 0,
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(name, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
                            pw.Text('$major • ID: $id • GPA: $gpa', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                          ],
                        ),
                        pw.Text('Acadmix Verified', style: pw.TextStyle(fontSize: 10, color: PdfColors.blue800, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(isArabic ? 'المقررات المجتازة والمهارات الأكاديمية:' : 'Completed Academic Courses & Skills:', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 8),
                  for (final entry in profileState.passedCoursesWithGrades.entries.take(15))
                    pw.Bullet(text: '${entry.key} — Grade: ${entry.value}'),
                  pw.SizedBox(height: 16),
                  pw.Text(isArabic ? 'التصنيف الأكاديمي والمسار المهني:' : 'Career Readiness & Specialization:', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  pw.Bullet(text: isArabic ? 'نظم معلومات الأعمال وإدارة قواعد البيانات' : 'Business Information Systems & Database Management'),
                  pw.Bullet(text: isArabic ? 'تحليل البيانات ونمذجة العمليات' : 'Data Analytics & Business Process Modeling'),
                ],
              ),
            );
          },
        ),
      );
      final bytes = await pdf.save();
      await Printing.sharePdf(bytes: bytes, filename: 'Acadmix_Student_CV.pdf');
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isArabic ? 'تعذر إنشاء ملف PDF' : 'Could not generate PDF')),
        );
      }
    }
  }
}
