/// Official EELU Faculty of Commercial Studies and Business Administration
/// final exam schedule, Fall 2026/2027 (first semester).
///
/// Source (official university PDF, announced 14/12/2026):
/// https://eelu.edu.eg/api/pdf/1797258311982-BA_Final_Exam_Schedule_Fall_26-27_12-10.pdf
/// Announcement:
/// https://eelu.edu.eg/News/Announcement%20of%20end-of-first%20semester%20exam%20schedules%20for%20the%20academic%20year%202026-2027
///
/// Session 1 runs 09:00-11:00 and session 3 runs 14:00-16:00, as printed
/// in the official PDF. The PDF gives no exam venue: each student's
/// committee/venue is available only through the individual exam-committee
/// lookup at https://services.eelu.edu.eg/ExamCommittee . No submission
/// deadlines are published, so none are shown here.
class OfficialExam {
  final DateTime date;

  /// 1 = 09:00-11:00, 3 = 14:00-16:00 (official session numbering).
  final int session;
  final String courseName;

  const OfficialExam({
    required this.date,
    required this.session,
    required this.courseName,
  });

  String get timeRange => session == 1 ? '09:00-11:00' : '14:00-16:00';

  /// Name without the "(Old & New)" curriculum note, for matching against
  /// the student's registered course names.
  String get normalizedName => courseName
      .replaceAll('(Old & New)', '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ');
}

class OfficialExamSchedule {
  static const String sourceUrl =
      'https://eelu.edu.eg/api/pdf/1797258311982-BA_Final_Exam_Schedule_Fall_26-27_12-10.pdf';
  static const String announcementUrl =
      'https://eelu.edu.eg/News/Announcement%20of%20end-of-first%20semester%20exam%20schedules%20for%20the%20academic%20year%202026-2027';
  static const String committeeLookupUrl =
      'https://services.eelu.edu.eg/ExamCommittee';
  static const String termLabelAr = 'نهاية الفصل الدراسي الأول 2026/2027';
  static const String termLabelEn = 'Fall 2026/2027 finals';

  static final List<OfficialExam> exams = [
    OfficialExam(
      date: DateTime(2027, 1, 2),
      session: 1,
      courseName: 'Principles of Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 2),
      session: 3,
      courseName: 'Financial Reporting',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 2),
      session: 3,
      courseName: 'Consumer Behavior',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 2),
      session: 3,
      courseName: 'Principles of Investment (Old & New)',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 2),
      session: 3,
      courseName: 'Advanced Financial Accounting',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 3),
      session: 1,
      courseName: 'English Language 2',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 3),
      session: 1,
      courseName: 'Introduction to Business Informatics',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 3),
      session: 3,
      courseName: 'Knowledge Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 3),
      session: 3,
      courseName: 'Marketing Research',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 4),
      session: 3,
      courseName: 'Cost Accounting 1 (Old & New)',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 4),
      session: 3,
      courseName: 'Enterprise Systems and Applications',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 4),
      session: 3,
      courseName: 'Marketing Communications',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 5),
      session: 1,
      courseName: 'Money and Banking',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 5),
      session: 3,
      courseName: 'Financial Markets and Institutions',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 5),
      session: 3,
      courseName: 'Financial Statement Analysis',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 6),
      session: 1,
      courseName: 'Business Mathematics',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 6),
      session: 1,
      courseName: 'Quantitative Methods for Business',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 6),
      session: 1,
      courseName: 'Business Law',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 9),
      session: 1,
      courseName: 'Introduction to Behavioral Sciences',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 9),
      session: 1,
      courseName: 'Human Resource Management (Old & New)',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 9),
      session: 3,
      courseName: 'Feasibility Study',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 9),
      session: 3,
      courseName: 'Project Feasibility Study',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 10),
      session: 1,
      courseName: 'Microeconomics',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 10),
      session: 3,
      courseName: 'Strategic Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 10),
      session: 3,
      courseName: 'Management Information Systems 1',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 10),
      session: 3,
      courseName: 'Project Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 11),
      session: 1,
      courseName: 'Business Environment and Ethics',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 11),
      session: 3,
      courseName: 'Materials Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 12),
      session: 3,
      courseName: 'Entrepreneurial Organizations',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 12),
      session: 3,
      courseName: 'Managerial Accounting 1',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 13),
      session: 1,
      courseName: 'Principles of Finance',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 13),
      session: 3,
      courseName: 'Marketing Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 13),
      session: 3,
      courseName: 'Integrated Marketing Communications',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 13),
      session: 3,
      courseName: 'Financial Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 14),
      session: 1,
      courseName: 'Principles of Accounting 1',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 14),
      session: 1,
      courseName: 'Principles of Accounting',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 14),
      session: 3,
      courseName: 'Contemporary Management Issues',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 14),
      session: 3,
      courseName: 'Quality Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 16),
      session: 1,
      courseName: 'Introduction to Information Technology',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 16),
      session: 1,
      courseName: 'Computer Science 1',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 16),
      session: 3,
      courseName: 'Database Management Systems',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 16),
      session: 3,
      courseName: 'Auditing',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 17),
      session: 1,
      courseName: 'Macroeconomics',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 17),
      session: 3,
      courseName: 'International Marketing',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 17),
      session: 3,
      courseName: 'Accounting Information Systems',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 18),
      session: 1,
      courseName: 'Principles of Marketing',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 18),
      session: 1,
      courseName: 'Marketing Principles',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 18),
      session: 3,
      courseName: 'Supply Chain Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 18),
      session: 3,
      courseName: 'Digital Marketing',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 19),
      session: 3,
      courseName: 'Tax Accounting',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 19),
      session: 3,
      courseName: 'Accounting for Financial Institutions',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 20),
      session: 1,
      courseName: 'Business Communication',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 20),
      session: 3,
      courseName: 'E-Commerce',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 20),
      session: 3,
      courseName: 'Operations Research',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 21),
      session: 1,
      courseName: 'Organizational Behavior',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 21),
      session: 3,
      courseName: 'Risk Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 21),
      session: 3,
      courseName: 'Entrepreneurship and Innovation Management',
    ),
    OfficialExam(
      date: DateTime(2027, 1, 21),
      session: 3,
      courseName: 'Human Resources Development',
    ),
  ];

  /// Exams whose course name matches one of [registeredCourseNames]
  /// (case-insensitive, ignoring the "(Old & New)" note).
  static List<OfficialExam> forRegisteredCourses(
    Iterable<String> registeredCourseNames,
  ) {
    final wanted = registeredCourseNames
        .map((n) => n.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' '))
        .toSet();
    return exams.where((e) => wanted.contains(e.normalizedName)).toList();
  }
}
