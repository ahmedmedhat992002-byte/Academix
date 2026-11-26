enum PetitionType {
  absenceExcuse,
  gradeAppeal,
  creditOverload,
  courseWithdrawal,
  general,
}

class AcademicPetition {
  final String id;
  final String studentId;
  final String studentName;
  final PetitionType type;
  final String courseCode;
  final String reason;
  String status; // 'pending', 'approved', 'rejected'
  String? advisorFeedback;
  final DateTime submittedAt;
  DateTime? reviewedAt;

  AcademicPetition({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.type,
    required this.courseCode,
    required this.reason,
    this.status = 'pending',
    this.advisorFeedback,
    required this.submittedAt,
    this.reviewedAt,
  });

  String typeTitleAr() {
    switch (type) {
      case PetitionType.absenceExcuse:
        return 'عذر غياب طبي / قهري';
      case PetitionType.gradeAppeal:
        return 'تظلم على درجة (ميدتيرم / أعمال سنة)';
      case PetitionType.creditOverload:
        return 'طلب استثناء تسجيل ساعات إضافية';
      case PetitionType.courseWithdrawal:
        return 'طلب انسحاب رسمي من مقرر بعذر';
      case PetitionType.general:
        return 'التماس أكاديمي عام';
    }
  }

  String typeTitleEn() {
    switch (type) {
      case PetitionType.absenceExcuse:
        return 'Medical / Absence Excuse';
      case PetitionType.gradeAppeal:
        return 'Grade Grievance / Appeal';
      case PetitionType.creditOverload:
        return 'Credit Overload Exception';
      case PetitionType.courseWithdrawal:
        return 'Course Withdrawal Petition';
      case PetitionType.general:
        return 'General Academic Petition';
    }
  }

  String statusTitleAr() {
    switch (status) {
      case 'approved':
        return 'مقبول ومعتمد ✅';
      case 'rejected':
        return 'مرفوض ❌';
      default:
        return 'قيد المراجعة ⏳';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'studentName': studentName,
        'type': type.name,
        'courseCode': courseCode,
        'reason': reason,
        'status': status,
        'advisorFeedback': advisorFeedback,
        'submittedAt': submittedAt.toIso8601String(),
        'reviewedAt': reviewedAt?.toIso8601String(),
      };

  factory AcademicPetition.fromJson(Map<String, dynamic> json) {
    return AcademicPetition(
      id: json['id'] ?? '',
      studentId: json['studentId'] ?? '',
      studentName: json['studentName'] ?? '',
      type: PetitionType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => PetitionType.general,
      ),
      courseCode: json['courseCode'] ?? 'General',
      reason: json['reason'] ?? '',
      status: json['status'] ?? 'pending',
      advisorFeedback: json['advisorFeedback'],
      submittedAt: DateTime.tryParse(json['submittedAt'] ?? '') ?? DateTime.now(),
      reviewedAt: DateTime.tryParse(json['reviewedAt'] ?? ''),
    );
  }
}
