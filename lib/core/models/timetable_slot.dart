class TimetableSlot {
  final String id;
  final String courseCode;
  final String dayNameAr;
  final String dayNameEn;
  final int dayIndex; // 0: Sun, 1: Mon, 2: Tue, 3: Wed, 4: Thu
  final String startTime;
  final String endTime;
  final bool isOnline;
  final String hallOrLink;
  final String instructor;
  final bool isLab;
  final String semester; // e.g. 'خريف 2026 (Fall 2026)'
  final String academicYear; // e.g. 'Freshman (Year 1)', 'All Levels'
  final String? section;
  final String? notes;

  const TimetableSlot({
    String? id,
    required this.courseCode,
    required this.dayNameAr,
    required this.dayNameEn,
    required this.dayIndex,
    required this.startTime,
    required this.endTime,
    required this.isOnline,
    required this.hallOrLink,
    required this.instructor,
    this.isLab = false,
    this.semester = 'خريف 2026 (Fall 2026)',
    this.academicYear = 'All Levels',
    this.section,
    this.notes,
  }) : id = id ?? '${courseCode}_${dayIndex}_${startTime}_${isLab ? 'lab' : 'lec'}';

  TimetableSlot copyWith({
    String? id,
    String? courseCode,
    String? dayNameAr,
    String? dayNameEn,
    int? dayIndex,
    String? startTime,
    String? endTime,
    bool? isOnline,
    String? hallOrLink,
    String? instructor,
    bool? isLab,
    String? semester,
    String? academicYear,
    String? section,
    String? notes,
  }) {
    return TimetableSlot(
      id: id ?? this.id,
      courseCode: courseCode ?? this.courseCode,
      dayNameAr: dayNameAr ?? this.dayNameAr,
      dayNameEn: dayNameEn ?? this.dayNameEn,
      dayIndex: dayIndex ?? this.dayIndex,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isOnline: isOnline ?? this.isOnline,
      hallOrLink: hallOrLink ?? this.hallOrLink,
      instructor: instructor ?? this.instructor,
      isLab: isLab ?? this.isLab,
      semester: semester ?? this.semester,
      academicYear: academicYear ?? this.academicYear,
      section: section ?? this.section,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseCode': courseCode,
        'dayNameAr': dayNameAr,
        'dayNameEn': dayNameEn,
        'dayIndex': dayIndex,
        'startTime': startTime,
        'endTime': endTime,
        'isOnline': isOnline,
        'hallOrLink': hallOrLink,
        'instructor': instructor,
        'isLab': isLab,
        'semester': semester,
        'academicYear': academicYear,
        'section': section,
        'notes': notes,
      };

  factory TimetableSlot.fromJson(Map<String, dynamic> json) {
    return TimetableSlot(
      id: json['id']?.toString(),
      courseCode: json['courseCode']?.toString() ?? '',
      dayNameAr: json['dayNameAr']?.toString() ?? 'الأحد',
      dayNameEn: json['dayNameEn']?.toString() ?? 'Sunday',
      dayIndex: (json['dayIndex'] as num?)?.toInt() ?? 0,
      startTime: json['startTime']?.toString() ?? '09:00',
      endTime: json['endTime']?.toString() ?? '11:00',
      isOnline: json['isOnline'] == true,
      hallOrLink: json['hallOrLink']?.toString() ?? '',
      instructor: json['instructor']?.toString() ?? '',
      isLab: json['isLab'] == true,
      semester: json['semester']?.toString() ?? 'خريف 2026 (Fall 2026)',
      academicYear: json['academicYear']?.toString() ?? 'All Levels',
      section: json['section']?.toString(),
      notes: json['notes']?.toString(),
    );
  }
}
