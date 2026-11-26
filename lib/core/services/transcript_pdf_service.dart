import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../features/onboarding/data/eelu_courses_catalog.dart';
import '../../features/onboarding/data/models/academic_course.dart';
import '../../features/onboarding/presentation/cubit/academic_profile_cubit.dart';

class TranscriptPdfService {
  TranscriptPdfService._();
  static final TranscriptPdfService instance = TranscriptPdfService._();

  Future<Uint8List> generateTranscriptPdf({
    required AcademicProfileState profileState,
    required bool isArabic,
  }) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final passedEntries = profileState.passedCoursesWithGrades.entries.toList();
    final currentCodes = profileState.currentTermCourseCodes.toList();
    final standing = PassedCourseRecord.standingFromGpa(
      profileState.cumulativeGpa,
      isArabic,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (pw.Context context) {
          return [
            // 1. University Header
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 12),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.blue900, width: 2),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: isArabic
                        ? pw.CrossAxisAlignment.start
                        : pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'الجامعة المصرية للتعلم الإلكتروني الأهلية (EELU)',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 12,
                          color: PdfColors.blue900,
                        ),
                      ),
                      pw.Text(
                        'كلية الدراسات التجارية وإدارة نظم المعلومات',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.Text(
                        isArabic
                            ? 'بيان درجات وسجل أكاديمي استرشادي'
                            : 'Unofficial Academic Transcript',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 10.5,
                          color: PdfColors.teal700,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        isArabic ? 'تاريخ الإصدار: $dateStr' : 'Issued: $dateStr',
                        style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.grey700),
                      ),
                      pw.Text(
                        isArabic ? 'الرقم الجامعي: ${profileState.studentId}' : 'ID: ${profileState.studentId}',
                        style: pw.TextStyle(font: fontBold, fontSize: 10, color: PdfColors.blue900),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),

            // 2. Student Summary Box
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColors.blue200),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        isArabic
                            ? 'الطالب: ${profileState.studentName}'
                            : 'Student: ${profileState.studentName}',
                        style: pw.TextStyle(font: fontBold, fontSize: 11),
                      ),
                      pw.Text(
                        isArabic
                            ? 'التقدير العام: $standing'
                            : 'Standing: $standing',
                        style: pw.TextStyle(font: fontBold, fontSize: 10.5, color: PdfColors.blue900),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 6),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        isArabic
                            ? 'التخصص: ${profileState.majorDepartment} | الفرعي: ${profileState.minorDepartment}'
                            : 'Major: ${profileState.majorDepartment} | Minor: ${profileState.minorDepartment}',
                        style: pw.TextStyle(font: font, fontSize: 9.5),
                      ),
                      pw.Text(
                        isArabic
                            ? 'المعدل التراكمي: ${profileState.cumulativeGpa.toStringAsFixed(2)} / 4.00'
                            : 'Cumulative GPA: ${profileState.cumulativeGpa.toStringAsFixed(2)} / 4.00',
                        style: pw.TextStyle(font: fontBold, fontSize: 10.5, color: PdfColors.teal800),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    isArabic
                        ? 'الساعات المنجزة: ${profileState.completedCredits} ساعة | مسجلة حالياً: ${profileState.currentTermCredits} ساعة'
                        : 'Completed Credits: ${profileState.completedCredits} hrs | Current Term: ${profileState.currentTermCredits} hrs',
                    style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.grey800),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // 3. Completed Courses Table
            pw.Text(
              isArabic ? 'أولاً: المقررات المجتازة والمنتهية' : '1. Completed Courses Record',
              style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.blue900),
            ),
            pw.SizedBox(height: 8),
            if (passedEntries.isEmpty)
              pw.Text(
                isArabic ? 'لا توجد مقررات منتهية مسجلة حتى الآن.' : 'No completed courses recorded yet.',
                style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.grey600),
              )
            else
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
                headerStyle: pw.TextStyle(font: fontBold, fontSize: 9.5, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
                cellStyle: pw.TextStyle(font: font, fontSize: 9),
                cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                headers: isArabic
                    ? ['النقاط', 'التقدير', 'الساعات', 'اسم المقرر', 'الكود']
                    : ['Code', 'Course Title', 'Credits', 'Grade', 'Points'],
                data: passedEntries.map((e) {
                  final course = EeluCoursesCatalog.allCourses.firstWhere(
                    (c) => c.code == e.key,
                    orElse: () => AcademicCourse(
                      code: e.key,
                      nameEn: e.key,
                      nameAr: e.key,
                      credits: 3,
                      category: 'Major',
                    ),
                  );
                  final rec = PassedCourseRecord(course: course, grade: e.value);
                  return isArabic
                      ? [
                          rec.gradePoints.toStringAsFixed(1),
                          e.value,
                          '${course.credits}',
                          course.nameAr,
                          course.code,
                        ]
                      : [
                          course.code,
                          course.nameEn,
                          '${course.credits}',
                          e.value,
                          rec.gradePoints.toStringAsFixed(1),
                        ];
                }).toList(),
              ),
            pw.SizedBox(height: 16),

            // 4. Current Term Courses
            pw.Text(
              isArabic ? 'ثانياً: المقررات المسجلة للفصل الحالي' : '2. Current Term Enrolled Courses',
              style: pw.TextStyle(font: fontBold, fontSize: 11, color: PdfColors.teal800),
            ),
            pw.SizedBox(height: 8),
            if (currentCodes.isEmpty)
              pw.Text(
                isArabic ? 'لم يتم تسجيل مقررات للفصل الحالي.' : 'No courses enrolled for current term.',
                style: pw.TextStyle(font: font, fontSize: 9.5, color: PdfColors.grey600),
              )
            else
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
                headerStyle: pw.TextStyle(font: fontBold, fontSize: 9.5, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
                cellStyle: pw.TextStyle(font: font, fontSize: 9),
                cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                headers: isArabic
                    ? ['التصنيف', 'الساعات', 'اسم المقرر', 'الكود']
                    : ['Code', 'Course Title', 'Credits', 'Category'],
                data: currentCodes.map((code) {
                  final course = EeluCoursesCatalog.allCourses.firstWhere(
                    (c) => c.code == code,
                    orElse: () => AcademicCourse(
                      code: code,
                      nameEn: code,
                      nameAr: code,
                      credits: 3,
                      category: 'Major',
                    ),
                  );
                  return isArabic
                      ? [course.category, '${course.credits}', course.nameAr, course.code]
                      : [course.code, course.nameEn, '${course.credits}', course.category];
                }).toList(),
              ),
            pw.SizedBox(height: 24),

            // 5. Footer Signature Block
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    pw.Text(
                      isArabic ? 'اعتماد المرشد الأكاديمي' : 'Academic Advisor',
                      style: pw.TextStyle(font: fontBold, fontSize: 9.5),
                    ),
                    pw.SizedBox(height: 18),
                    pw.Text('____________________', style: pw.TextStyle(font: font, fontSize: 9)),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text(
                      isArabic ? 'شؤون الطلاب والختم الرسمي' : 'Registrar & Stamp',
                      style: pw.TextStyle(font: fontBold, fontSize: 9.5),
                    ),
                    pw.SizedBox(height: 18),
                    pw.Text('____________________', style: pw.TextStyle(font: font, fontSize: 9)),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  Future<void> printOrShareTranscript({
    required AcademicProfileState profileState,
    required bool isArabic,
  }) =>
      printAndExportTranscript(
        profileState: profileState,
        isArabic: isArabic,
      );

  Future<void> printAndExportTranscript({
    required AcademicProfileState profileState,
    required bool isArabic,
  }) async {
    final bytes = await generateTranscriptPdf(
      profileState: profileState,
      isArabic: isArabic,
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: 'EELU_Transcript_${profileState.studentId}.pdf',
    );
  }
}
