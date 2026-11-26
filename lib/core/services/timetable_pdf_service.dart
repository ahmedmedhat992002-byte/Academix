import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/timetable_slot.dart';
import '../../features/onboarding/data/eelu_courses_catalog.dart';
import '../../features/onboarding/presentation/cubit/academic_profile_cubit.dart';

class TimetablePdfService {
  TimetablePdfService._();
  static final TimetablePdfService instance = TimetablePdfService._();

  static const List<String> daysAr = [
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
  ];

  static const List<String> daysEn = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
  ];

  /// Generates official academic timetable PDF
  Future<Uint8List> generateTimetablePdf({
    required AcademicProfileState profileState,
    required List<TimetableSlot> slots,
    bool isArabic = true,
    String semester = 'خريف 2026 (Fall 2026)',
  }) async {
    final pdf = pw.Document();

    final font = await PdfGoogleFonts.cairoRegular();
    final fontBold = await PdfGoogleFonts.cairoBold();
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final sortedSlots = List<TimetableSlot>.from(slots)
      ..sort((a, b) {
        if (a.dayIndex != b.dayIndex) return a.dayIndex.compareTo(b.dayIndex);
        return a.startTime.compareTo(b.startTime);
      });

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
        ),
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (pw.Context context) {
          return [
            // 1. Official Header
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
                        'الإدارة العامة لشؤون التعليم والطلاب والجداول الدراسية',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 9,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blue50,
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: PdfColors.blue200),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'جدول دراسي رسمي',
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 11,
                            color: PdfColors.blue900,
                          ),
                        ),
                        pw.Text(
                          semester,
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 9,
                            color: PdfColors.blue700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // 2. Student Info Card
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'اسم الطالب: ${profileState.studentName.isNotEmpty ? profileState.studentName : "طالب مقيد بالكلية"}',
                        style: pw.TextStyle(font: fontBold, fontSize: 10),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'الرقم الجامعي: ${profileState.studentId.isNotEmpty ? profileState.studentId : "20230145"}',
                        style: pw.TextStyle(font: font, fontSize: 9.5),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'البرنامج والتخصص: ${profileState.degreeProgram.isNotEmpty ? profileState.degreeProgram : "BIS"} (${profileState.majorDepartment})',
                        style: pw.TextStyle(font: fontBold, fontSize: 10),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'المعدل التراكمي (CGPA): ${profileState.cumulativeGpa} • الساعات المنجزة: ${profileState.completedCredits} س',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 9.5,
                          color: PdfColors.blue900,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'تاريخ الطباعة: $dateStr',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 9,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'المستوى: ${profileState.academicYear}',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 9,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),

            // 3. Timetable Table
            pw.Text(
              'بيان مواعيد المحاضرات والسكاشن الأسبوعية والقاعات الدراسية:',
              style: pw.TextStyle(
                font: fontBold,
                fontSize: 10.5,
                color: PdfColors.blue900,
              ),
            ),
            pw.SizedBox(height: 6),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(1.2), // اليوم
                1: pw.FlexColumnWidth(1.4), // التوقيت
                2: pw.FlexColumnWidth(1.1), // كود المادة
                3: pw.FlexColumnWidth(2.5), // اسم المقرر
                4: pw.FlexColumnWidth(1.2), // نوع الجلسة
                5: pw.FlexColumnWidth(2.0), // القاعة / الرابط
                6: pw.FlexColumnWidth(2.0), // أستاذ المقرر
              },
              children: [
                // Header
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue900),
                  children: [
                    for (final title in [
                      'اليوم',
                      'الموعد',
                      'الكود',
                      'اسم المقرر الدراسي',
                      'نوع الجلسة',
                      'مكان الحضور / القاعة',
                      'عضو هيئة التدريس',
                    ])
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: pw.Text(
                          title,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 8.5,
                            color: PdfColors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                // Rows
                for (int i = 0; i < sortedSlots.length; i++) ...[
                  () {
                    final slot = sortedSlots[i];
                    final course = EeluCoursesCatalog.allCourses.firstWhere(
                      (c) => c.code == slot.courseCode,
                      orElse: () => EeluCoursesCatalog.allCourses.first,
                    );
                    final isEven = i % 2 == 0;
                    final rowColor = isEven ? PdfColors.white : PdfColors.grey50;

                    return pw.TableRow(
                      decoration: pw.BoxDecoration(color: rowColor),
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 4,
                          ),
                          child: pw.Text(
                            isArabic ? slot.dayNameAr : slot.dayNameEn,
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(font: fontBold, fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 4,
                          ),
                          child: pw.Text(
                            '${slot.startTime} - ${slot.endTime}',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(font: font, fontSize: 7.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 4,
                          ),
                          child: pw.Text(
                            slot.courseCode,
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              font: fontBold,
                              fontSize: 8,
                              color: PdfColors.blue900,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 4,
                          ),
                          child: pw.Text(
                            isArabic ? course.nameAr : course.nameEn,
                            style: pw.TextStyle(font: font, fontSize: 8),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 4,
                          ),
                          child: pw.Text(
                            slot.isLab
                                ? 'سكشن عملي'
                                : (slot.isOnline ? 'محاضرة أونلاين' : 'محاضرة حرم'),
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              font: fontBold,
                              fontSize: 7.5,
                              color: slot.isLab
                                  ? PdfColors.purple800
                                  : (slot.isOnline
                                      ? PdfColors.blue800
                                      : PdfColors.green800),
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 4,
                          ),
                          child: pw.Text(
                            slot.isOnline ? 'أونلاين (Zoom Meeting)' : slot.hallOrLink,
                            style: pw.TextStyle(font: font, fontSize: 7.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 4,
                          ),
                          child: pw.Text(
                            slot.instructor,
                            style: pw.TextStyle(font: font, fontSize: 7.5),
                          ),
                        ),
                      ],
                    );
                  }(),
                ],
              ],
            ),
            pw.SizedBox(height: 18),

            // 4. Important Student Notices
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.amber50,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.amber200),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'تعليمات وإرشادات الحضور الأكاديمي الرسمية:',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 8.5,
                      color: PdfColors.amber900,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    '• يعتبر الحضور في المحاضرات والسكاشن إجبارياً، والحرمان من الامتحان النهائي يطبق في حال تجاوز نسبة الغياب 25% طبقاً للائحة.\n'
                    '• المحاضرات الأونلاين يتم الدخول إليها عبر الحساب الجامعي الرسمي المسجل لدى الجامعة.\n'
                    '• لا يجوز التواجد في قاعات أو سكاشن غير مسجلة في هذا الجدول إلا بموافقة المرشد الأكاديمي ورئاسة القسم.',
                    style: pw.TextStyle(font: font, fontSize: 7.5, color: PdfColors.grey800),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // 5. Signatures and Official Seals
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    pw.Text('المرشد الأكاديمي', style: pw.TextStyle(font: fontBold, fontSize: 9)),
                    pw.SizedBox(height: 25),
                    pw.Text('................................', style: pw.TextStyle(fontSize: 8)),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text('ختم شؤون التعليم والطلاب', style: pw.TextStyle(font: fontBold, fontSize: 9)),
                    pw.SizedBox(height: 25),
                    pw.Container(
                      width: 50,
                      height: 25,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.blue300, width: 1),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      alignment: pw.Alignment.center,
                      child: pw.Text('EELU SEAL', style: pw.TextStyle(font: fontBold, fontSize: 7, color: PdfColors.blue900)),
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text('وكيل الكلية لشؤون التعليم والطلاب', style: pw.TextStyle(font: fontBold, fontSize: 9)),
                    pw.SizedBox(height: 25),
                    pw.Text('أ.د. وكيل الكلية', style: pw.TextStyle(font: fontBold, fontSize: 8)),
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

  /// Print or Export directly
  Future<void> printOrExportTimetable({
    required AcademicProfileState profileState,
    required List<TimetableSlot> slots,
    bool isArabic = true,
    String semester = 'خريف 2026 (Fall 2026)',
  }) async {
    final bytes = await generateTimetablePdf(
      profileState: profileState,
      slots: slots,
      isArabic: isArabic,
      semester: semester,
    );

    await Printing.layoutPdf(
      name: 'EELU_Timetable_${profileState.studentId.isNotEmpty ? profileState.studentId : "Student"}.pdf',
      onLayout: (PdfPageFormat format) async => bytes,
    );
  }
}
