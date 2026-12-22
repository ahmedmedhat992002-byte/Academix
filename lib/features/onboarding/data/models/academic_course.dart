import '../../../academic_copilot/data/academic_copilot_data.dart';

/// Represents an academic course under the Faculty of Business & Management (Academix) bylaws.
class AcademicCourse {
  final String code;
  final String nameEn;
  final String nameAr;
  final int credits;
  final String category; // 'General', 'College', 'Major', 'Minor', 'Elective'
  final String
  department; // 'General', 'College', 'Management', 'E-Commerce', 'Finance', 'MIS', 'Marketing', 'Accounting'
  final bool isMandatory;
  final List<String> prerequisites;
  final int lectureHours;
  final int exerciseHours;
  final int labHours;
  final int minEarnedCredits;

  const AcademicCourse({
    required this.code,
    required this.nameEn,
    required this.nameAr,
    required this.credits,
    required this.category,
    this.department = 'College',
    this.isMandatory = true,
    this.prerequisites = const [],
    this.lectureHours = 3,
    this.exerciseHours = 1,
    this.labHours = 0,
    this.minEarnedCredits = 0,
  });

  /// Inferred academic year level: 1 (Freshman), 2 (Sophomore), 3 (Junior), 4 (Senior)
  int get yearLevel {
    final match = RegExp(r'\d').firstMatch(code);
    if (match != null) {
      final digit = int.tryParse(code[match.start]);
      if (digit != null && digit >= 1 && digit <= 4) return digit;
    }
    return 1;
  }

  /// Inferred semester: 1 (Fall / الترم الأول) or 2 (Spring / الترم الثاني)
  int get semester {
    // New-regulation Detailed Study Plan (Accounting & Management).
    const newPlanSemester1Codes = {
      'MGT101',
      'ACC101',
      'MTH101',
      'MKT101',
      'ECN101',
      'HU113',
      'MGT201',
      'BIS201',
      'HU201',
      'ECN201',
      'MGT202',
      'HU101',
      'HU111',
      'ACC301',
      'ACC302',
      'ACC303',
      'ACC304',
      'ACC311',
      'ACC401',
      'ACC402',
      'FIN303',
      'FIN401',
      'MGT405',
      'PC401',
      'MGT301',
      'MGT303',
      'MGT304',
      'MGT306',
      'MGT311',
      'MGT401',
      'MGT402',
      'BIS303',
      'BIS304',
      'BIS305',
      'FIN301',
      'FIN302',
    };
    if (newPlanSemester1Codes.contains(code)) return 1;
    const newPlanSemester2Codes = {
      'MGT102',
      'ACC102',
      'ECN102',
      'FIN101',
      'HU112',
      'HU211',
      'BUS201',
      'BUS202',
      'BUS203',
      'SCH201',
      'MTH201',
      'HU212',
      'ACC305',
      'ACC306',
      'ACC307',
      'ACC312',
      'ACC313',
      'ACC403',
      'ACC404',
      'ACC405',
      'ACC411',
      'ACC412',
      'PC402',
      'MGT305',
      'MGT302',
      'MGT307',
      'MGT312',
      'MGT313',
      'MGT403',
      'MGT404',
      'BIS401',
      'BIS405',
      'FIN304',
      'FIN311',
    };
    if (newPlanSemester2Codes.contains(code)) return 2;

    // Known specific assignments for freshman & sophomore curriculum
    const semester1Codes = {
      'HUM101',
      'HUM102',
      'MIS101',
      'MGT101',
      'ACC101',
      'BUS102',
      'ACC201',
      'ECN102',
      'MGT102',
      'MIS201',
      'HUM202',
      'FIN201',
      'MIS302',
      'MIS303',
      'MKT302',
      'MKT304',
      'ACC301',
      'ACC302',
      'FIN301',
      'FIN302',
      'ECM301',
      'ECM302',
      'MGT301',
      'MGT302',
      'MIS401',
      'MIS402',
      'MKT401',
      'ACC401',
      'FIN401',
      'ECM401',
      'MGT405',
      'PRJ401',
    };
    if (semester1Codes.contains(code)) return 1;

    const semester2Codes = {
      'HUM103',
      'ACC102',
      'ECN101',
      'MKT201',
      'HUM201',
      'BUS201',
      'MGT201',
      'MGT202',
      'BUS202',
      'MIS301',
      'ACC204',
      'BUS203',
      'MIS304',
      'MIS306',
      'MIS307',
      'MIS305',
      'MKT303',
      'MKT305',
      'MKT306',
      'ACC306',
      'ACC303',
      'ACC305',
      'ACC304',
      'FIN305',
      'FIN306',
      'FIN303',
      'FIN304',
      'ECM303',
      'ECM304',
      'ECM305',
      'MIS404',
      'MIS403',
      'MKT404',
      'ACC402',
      'FIN402',
      'MGT406',
      'PRJ402',
    };
    if (semester2Codes.contains(code)) return 2;

    // Fallback: Odd last digit = Semester 1, Even last digit = Semester 2
    final match = RegExp(r'\d{3}').firstMatch(code);
    if (match != null) {
      final numStr = match.group(0)!;
      final lastDigit = int.tryParse(numStr[2]) ?? 1;
      return (lastDigit % 2 == 1) ? 1 : 2;
    }
    return 1;
  }

  String localizedName(bool isArabic) => isArabic ? nameAr : nameEn;

  /// Subject nature classification: practical/coding, quantitative/math, or theoretical/management
  CourseNature get nature {
    if (code.startsWith('MIS') ||
        code.startsWith('BIS') ||
        code.startsWith('ECM') ||
        labHours > 0) {
      return CourseNature.practical;
    }
    if (code.startsWith('BUS') ||
        code.startsWith('ACC') ||
        code.startsWith('FIN') ||
        code.startsWith('ECN')) {
      return CourseNature.quantitative;
    }
    return CourseNature.theoretical;
  }
}

class PassedCourseRecord {
  final AcademicCourse course;
  final String grade; // 'A+', 'A', 'B+', 'B', 'C+', 'C', 'D+', 'D'

  const PassedCourseRecord({required this.course, required this.grade});

  /// Official Academix grade point conversion based on faculty bylaws
  double get gradePoints {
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

  /// Official Academix Standing descriptor
  static String standingFromGpa(double gpa, bool isArabic) {
    if (gpa >= 3.6) {
      return isArabic ? 'ممتاز (مرتبة شرف)' : 'Excellent (High Standing)';
    } else if (gpa >= 3.0) {
      return isArabic ? 'جيد جداً' : 'Very Good';
    } else if (gpa >= 2.5) {
      return isArabic ? 'جيد' : 'Good';
    } else if (gpa >= 2.0) {
      return isArabic ? 'مقبول' : 'Acceptable / Passing';
    } else if (gpa >= 1.5) {
      return isArabic ? 'ضعيف (إنذار أكاديمي)' : 'Weak (Academic Warning)';
    } else {
      return isArabic ? 'ضعيف جداً' : 'Very Weak';
    }
  }
}
