import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class OfficialAdvisorReportGenerator {
  OfficialAdvisorReportGenerator._();

  static Future<void> generateAndExportPdf({
    required List<Map<String, dynamic>> students,
    required bool isArabic,
    String advisorName = 'Dr. Academic Advisor',
  }) async {
    final pdf = pw.Document();

    final now = DateTime.now();
    final dateStr = '${now.day}/${now.month}/${now.year}';
    final totalCount = students.length;
    final atRiskCount = students.where((s) => s['warning'] == true).length;
    final approvedCount = students.where((s) {
      final st = (s['status'] ?? '').toString().toLowerCase();
      return st.contains('approved') || st.contains('admin_registered');
    }).length;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // University Header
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
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'EELU - National Electronic University',
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue900,
                        ),
                      ),
                      pw.Text(
                        'Faculty of Business Administration',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.Text(
                        'Academic Advising & Decision Support Unit',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'OFFICIAL REPORT',
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red800,
                        ),
                      ),
                      pw.Text(
                        'Date: $dateStr',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                      ),
                      pw.Text(
                        'Semester: Fall 2026/2027',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Report Title
            pw.Center(
              child: pw.Text(
                'STUDENT COHORT ACADEMIC STANDING & AT-RISK CLEARANCE REPORT',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.SizedBox(height: 12),

            // Metrics Summary Bar
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Text('Total Cohort: $totalCount Students',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Cleared / Approved: $approvedCount',
                      style: pw.TextStyle(fontSize: 10, color: PdfColors.green800, fontWeight: pw.FontWeight.bold)),
                  pw.Text('At-Risk / Probation: $atRiskCount',
                      style: pw.TextStyle(fontSize: 10, color: PdfColors.red800, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Students Table
            pw.TableHelper.fromTextArray(
              headers: [
                'Student ID',
                'Student Name',
                'Major',
                'Level',
                'GPA',
                'Attendance',
                'Standing',
                'Decision',
              ],
              data: students.map((s) {
                final double gpa = (s['gpa'] as num?)?.toDouble() ?? 0.0;
                final bool isWarn = s['warning'] == true;
                final status = (s['status'] ?? 'Pending').toString();
                return [
                  s['id']?.toString() ?? '—',
                  s['name']?.toString() ?? '—',
                  s['major']?.toString() ?? 'MIS',
                  s['level']?.toString() ?? 'Year 1',
                  gpa.toStringAsFixed(2),
                  s['attendance']?.toString() ?? '—',
                  isWarn ? 'PROBATION' : 'GOOD',
                  status,
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              cellAlignment: pw.Alignment.centerLeft,
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            ),
            pw.SizedBox(height: 24),

            // Recommendations & Observations
            pw.Text(
              'ADVISOR OBSERVATIONS & DEPARTMENTAL RECOMMENDATIONS:',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '1. Students on Academic Probation (GPA < 2.00) are placed under credit hour restriction (max 12-14 hours).',
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                  pw.Text(
                    '2. Mandatory academic counseling sessions have been scheduled for students at drop-risk in quantitative courses.',
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                  pw.Text(
                    '3. All credit clearance approvals recorded above adhere to university bylaws and prerequisite regulations.',
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 32),

            // Official Signatures
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Academic Advisor', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 28),
                    pw.Container(width: 120, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 4),
                    pw.Text(advisorName, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Head of Department', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 28),
                    pw.Container(width: 120, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 4),
                    pw.Text('Prof. Dr. Dept Chair', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text('Vice Dean of Academic Affairs', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 28),
                    pw.Container(width: 140, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 4),
                    pw.Text('Official University Seal', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'EELU_Academic_Advising_Report_${now.millisecondsSinceEpoch}.pdf',
    );
  }
}
