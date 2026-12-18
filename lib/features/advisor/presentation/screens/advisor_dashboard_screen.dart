import '../../../staff/presentation/student_record_screen.dart';
import '../widgets/official_advisor_report_generator.dart';
import '../../../timetable/presentation/widgets/semester_timetable_manager_view.dart';
import '../../../../core/models/academic_petition.dart';
import '../../../../core/services/academic_petitions_service.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../staff/presentation/staff_student_directory.dart';
import 'package:flutter/material.dart';
import '../../../onboarding/data/eelu_courses_catalog.dart';
import '../../../../shared/widgets/course_attendance_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/export/csv_export.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/registration/registration_policy.dart';
import '../../../../shared/widgets/csv_import_dialog.dart';
import '../../../../core/services/university_database_service.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../../auth/data/auth_service.dart';

class AdvisorDashboardScreen extends StatefulWidget {
  const AdvisorDashboardScreen({super.key});

  @override
  State<AdvisorDashboardScreen> createState() => _AdvisorDashboardScreenState();
}

class _AdvisorDashboardScreenState extends State<AdvisorDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  bool _isLoading = true;
  List<Map<String, dynamic>> _realStudents = [];
  List<AcademicPetition> _petitions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
    );
    _loadRealStudents();
    _loadPetitions();
    AcademicPetitionsService.petitionsNotifier.addListener(_onPetitionsUpdated);
  }

  void _onPetitionsUpdated() {
    if (mounted) _loadPetitions();
  }

  Future<void> _loadPetitions() async {
    final list = await AcademicPetitionsService.instance.getAllPetitions();
    if (mounted) setState(() => _petitions = list);
  }

  Future<Set<String>?> _assignedOwners() async {
    final client = SupabaseConfig.client;
    final user = client?.auth.currentUser;
    if (SupabaseConfig.demo || client == null || user == null) return null;
    final advisor = user.id;
    final owners = <String>{};
    for (var start = 0; ; start += 200) {
      final rows = await client
          .from('advisor_assignments')
          .select('student')
          .eq('advisor', advisor)
          .order('student')
          .range(start, start + 199);
      owners.addAll(rows.map((r) => r['student'] as String));
      if (rows.length < 200) return owners;
    }
  }

  Future<void> _loadRealStudents() async {
    setState(() => _isLoading = true);
    try {
      final students = await UniversityDatabaseService.instance.getAllStudents(
        owners: await _assignedOwners(),
      );
      if (mounted) setState(() => _realStudents = students);
    } catch (error, stack) {
      AppLogger.warning('adviser.loadStudents', error, stack);
      if (mounted) {
        final ar = AppStrings.of(context).isArabic;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ar
                  ? 'تعذر تحميل الطلاب. تحقق من الاتصال ثم أعد المحاولة.'
                  : 'Unable to load students. Check your connection and retry.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    AcademicPetitionsService.petitionsNotifier.removeListener(_onPetitionsUpdated);
    _tabController.dispose();
    super.dispose();
  }

  /// Adviser reviews only year-2+ pending registrations; first-year
  /// records are Admin-finalised and view-only here.
  bool _canReview(Map<String, dynamic> student) =>
      RegistrationPolicy.canAdviserReview(
        studentYear: RegistrationPolicy.yearLevelFromText(
          student['level'] ?? student['academicYear'],
        ),
        status: RegistrationPolicy.statusFromText(student['status']),
      );

  void _approveRegistration(Map<String, dynamic> student, bool isArabic) async {
    if (!_canReview(student)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'هذا التسجيل غير قابل لمراجعة المرشد (سنة أولى أو غير معلق).'
                : 'This registration is not open to Adviser review.',
          ),
        ),
      );
      return;
    }
    try {
      await UniversityDatabaseService.instance.updateStudentApprovalStatus(
        student['id'],
        RegistrationPolicy.statusValue(RegistrationStatus.approved),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
      return;
    }
    if (!mounted) return;
    setState(() => student['status'] = 'approved');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'تم اعتماد تسجيل المواد للطالب: ${student['name']} بنجاح 🟢'
              : 'Approved course registration for ${student['name']} 🟢',
        ),
        backgroundColor: AppColors.accentTeal,
      ),
    );
  }

  Future<void> _requestRevision(Map<String, dynamic> student, bool ar) async {
    final enrolled = List<String>.from(student['courses'] ?? []);
    if (enrolled.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ar ? 'لا توجد مواد مسجلة' : 'No registered courses'),
        ),
      );
      return;
    }
    final catalog =
        EeluCoursesCatalog.allCourses
            .map((c) => c.code)
            .toSet()
            .difference(enrolled.toSet())
            .toList()
          ..sort();
    var selected = enrolled.first, alternative = '', reason = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => AlertDialog(
          title: Text(ar ? 'طلب تعديل التسجيل' : 'Request registration change'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selected,
                decoration: InputDecoration(
                  labelText: ar
                      ? 'المادة المطلوب تعديلها'
                      : 'Registered course',
                ),
                items: [
                  for (final code in enrolled)
                    DropdownMenuItem(value: code, child: Text(code)),
                ],
                onChanged: (v) {
                  if (v != null) change(() => selected = v);
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: alternative,
                decoration: InputDecoration(
                  labelText: ar ? 'البديل المقترح' : 'Suggested replacement',
                ),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(ar ? 'بدون بديل' : 'No replacement'),
                  ),
                  for (final code in catalog)
                    DropdownMenuItem(value: code, child: Text(code)),
                ],
                onChanged: (v) {
                  if (v != null) change(() => alternative = v);
                },
              ),
              TextField(
                maxLength: 1000,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: ar ? 'سبب التعديل' : 'Reason',
                ),
                onChanged: (v) => change(() => reason = v.trim()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ar ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: reason.isEmpty ? null : () => Navigator.pop(ctx, true),
              child: Text(ar ? 'إرسال' : 'Send'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await UniversityDatabaseService.instance.requestRevision(
        student,
        selected,
        alternative.isEmpty ? null : alternative,
        reason,
      );
      if (mounted) setState(() => student['status'] = 'revision_requested');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _showGuidanceModal(Map<String, dynamic> student, bool isArabic) {
    final noteCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppDimensions.radiusModal),
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.school_rounded,
                      color: AppColors.primaryRoyalBlue,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isArabic
                          ? 'إرشاد أكاديمي مباشر'
                          : 'Direct Academic Guidance',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isArabic
                      ? 'إرسال توجيه مخصص للطالب: ${student['name']} (كود: ${student['id']})'
                      : 'Send advisory counsel to: ${student['name']} (${student['id']})',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                CourseAttendanceList(
                  ar: isArabic,
                  rows: List<Map<String, dynamic>>.from(
                    student['courseAttendance'] ?? [],
                  ),
                ),
                TextField(
                  controller: noteCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'اكتب نصائح المرشد الأكاديمي وخطة تجاوز الإنذار أو مواد التحسين...'
                        : 'Write advisor recommendations, improvement plan...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavyDeep,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () async {
                    final note = noteCtrl.text.trim();
                    if (note.isEmpty) return;
                    try {
                      await UniversityDatabaseService.instance
                          .saveAdvisorGuidance(student['id'], note);
                    } catch (_) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isArabic
                                  ? 'تعذّر حفظ التوجيه'
                                  : 'Could not save guidance',
                            ),
                          ),
                        );
                      }
                      return;
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _loadRealStudents();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic
                              ? 'تم حفظ التوجيه في سجل الطالب'
                              : 'Guidance saved to the student record.',
                        ),
                        backgroundColor: AppColors.accentTeal,
                      ),
                    );
                  },
                  child: Text(
                    isArabic ? 'حفظ في سجل الطالب' : 'Send to Student Record',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteStudent(Map<String, dynamic> student, bool isArabic) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isArabic ? 'حذف الطالب' : 'Delete Student'),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من حذف الطالب ${student['name']} (كود: ${student['id']}) من سجلك الإرشادي؟'
              : 'Are you sure you want to remove student ${student['name']} (${student['id']})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructiveRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isArabic ? 'حذف' : 'Delete', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await UniversityDatabaseService.instance.deleteStudent(student['id']);
      await _loadRealStudents();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isArabic ? 'تم حذف الطالب بنجاح' : 'Student removed successfully'),
          ),
        );
      }
    }
  }

  Future<void> _showAddStudentModal(bool isArabic) async {
    final nameCtrl = TextEditingController();
    final idCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final gpaCtrl = TextEditingController();
    String selectedMajor = 'Computer Science (علوم الحاسب)';
    String selectedLevel = 'Freshman (Year 1)';

    final majors = [
      'Computer Science (علوم الحاسب)',
      'Artificial Intelligence (الذكاء الاصطناعي)',
      'MIS (نظم معلومات إدارية)',
      'E-Commerce (تجارة إلكترونية)',
      'Accounting & Finance (المحاسبة والتمويل)',
      'Management (إدارة أعمال)',
    ];

    final levels = [
      'Freshman (Year 1)',
      'Sophomore (Year 2)',
      'Junior (Year 3)',
      'Senior (Year 4)',
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primaryRoyalBlue),
                    const SizedBox(width: 8),
                    Text(
                      isArabic ? 'إضافة طالب جديد للمرشد الأكاديمي' : 'Add New Student Record',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'اسم الطالب الكامل' : 'Student Full Name',
                    prefixIcon: const Icon(Icons.person_outline, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: idCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'الرقم الجامعي (ID)' : 'Student ID',
                          prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: gpaCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'GPA (0.0 - 4.0)',
                          prefixIcon: const Icon(Icons.grade_outlined, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'البريد الإلكتروني' : 'Email Address',
                    prefixIcon: const Icon(Icons.email_outlined, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedMajor,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'التخصص الأكاديمي' : 'Major',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: majors.map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedMajor = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedLevel,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'الفرقة الدراسية' : 'Academic Level',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  items: levels.map((l) => DropdownMenuItem(value: l, child: Text(l, style: const TextStyle(fontSize: 13)))).toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedLevel = v);
                  },
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Text(
                    isArabic
                        ? 'المرشد لا يختار مقررات للطالب: تسجيل الفرقة الأولى يتم بواسطة الإدارة، ومن الفرقة الثانية يسجل الطالب بنفسه ويراجع المرشد تسجيله المعلق فقط.'
                        : 'Advisers do not select courses for students: Admin registers first-year students; from year two the student registers and the Adviser only reviews the pending registration.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryRoyalBlue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final id = idCtrl.text.trim();
                    if (name.isEmpty || id.isEmpty) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(isArabic ? 'يرجى إدخال اسم الطالب والرقم الجامعي' : 'Please enter student name and ID')),
                      );
                      return;
                    }
                    final gpa = double.tryParse(gpaCtrl.text.trim()) ?? 3.0;
                    final email = emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : '$id@eelu.edu.eg';
                    await UniversityDatabaseService.instance.saveOrUpdateStudent(
                      studentId: id,
                      name: name,
                      email: email,
                      major: selectedMajor,
                      gpa: gpa,
                      currentCourses: const [],
                      level: selectedLevel,
                      approvalStatus: 'draft',
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _loadRealStudents();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isArabic ? 'تم حفظ الطالب وإضافته بنجاح ✅' : 'Student record added successfully ✅'),
                        backgroundColor: AppColors.accentTeal,
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(isArabic ? 'حفظ وإضافة الطالب' : 'Save Student'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.psychology_alt_rounded,
                color: AppColors.primaryRoyalBlue,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isArabic ? 'بوابة المرشد الأكاديمي' : 'Academic Advisor Portal',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.picture_as_pdf_rounded,
              color: AppColors.primaryRoyalBlue,
            ),
            tooltip: isArabic ? 'تصدير التقرير الرسمي PDF' : 'Official PDF Report',
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isArabic
                        ? 'جاري إعداد وتصدير تقرير الإرشاد الأكاديمي الرسمي...'
                        : 'Generating official academic advising report PDF...',
                  ),
                ),
              );
              await OfficialAdvisorReportGenerator.generateAndExportPdf(
                students: _realStudents,
                isArabic: isArabic,
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.download_outlined,
              color: AppColors.primaryRoyalBlue,
            ),
            tooltip: isArabic ? 'تصدير تقرير الطلاب CSV' : 'Export students CSV',
            onPressed: () async {
              try {
                final saved = await saveCsvFile(
                  fileName: 'academix-adviser-students.csv',
                  csv: CsvExport.studentsReport(_realStudents),
                );
                if (!context.mounted || !saved) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isArabic
                          ? 'تم تصدير تقرير الطلاب CSV 🟢'
                          : 'Students CSV exported 🟢',
                    ),
                    backgroundColor: AppColors.accentTeal,
                  ),
                );
              } catch (error, stack) {
                AppLogger.error('adviser.exportStudents', error, stack);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error.toString())),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.person_add_alt_1_rounded,
              color: AppColors.primaryRoyalBlue,
            ),
            tooltip: isArabic ? 'إضافة طالب جديد' : 'Add Student',
            onPressed: () => _showAddStudentModal(isArabic),
          ),
          IconButton(
            icon: const Icon(
              Icons.calendar_month_rounded,
              color: AppColors.primaryRoyalBlue,
            ),
            tooltip: isArabic ? 'الجدول الدراسي الفصلي' : 'Semester Timetable',
            onPressed: () => _tabController.animateTo(3),
          ),
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.primaryRoyalBlue,
            ),
            tooltip: isArabic ? 'تحديث البيانات' : 'Refresh',
            onPressed: _loadRealStudents,
          ),
          TextButton.icon(
            onPressed: () => context.go('/analytics'),
            icon: const Icon(
              Icons.person_search_rounded,
              size: 16,
              color: AppColors.primaryRoyalBlue,
            ),
            label: Text(
              isArabic ? 'واجهة الطالب' : 'Student View',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryRoyalBlue,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.destructiveRed,
              size: 20,
            ),
            tooltip: isArabic ? 'تسجيل الخروج' : 'Sign Out',
            onPressed: () async {
              await AuthService().signOut();
              if (!context.mounted) return;
              context.read<AcademicProfileCubit>().resetProfile();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          controller: _tabController,
          labelColor: AppColors.primaryRoyalBlue,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primaryRoyalBlue,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
          ),
          tabs: [
            Tab(
              icon: const Icon(Icons.checklist_rtl_rounded, size: 18),
              text: isArabic
                  ? 'اعتماد المواد (${_realStudents.where(_canReview).length})'
                  : 'Approvals (${_realStudents.where(_canReview).length})',
            ),
            Tab(
              icon: const Icon(Icons.people_alt_outlined, size: 18),
              text: isArabic
                  ? 'الطلاب المعيّنون (${_realStudents.length})'
                  : 'Assigned students (${_realStudents.length})',
            ),
            Tab(
              icon: const Icon(Icons.auto_graph_rounded, size: 18),
              text: isArabic ? 'تحليلات الدفعة' : 'Cohort Insights',
            ),
            Tab(
              icon: const Icon(Icons.calendar_month_rounded, size: 18),
              text: isArabic ? 'الجدول الدراسي' : 'Timetable',
            ),
            Tab(
              icon: const Icon(Icons.people_outline),
              text: isArabic ? 'دليل الطلاب' : 'All students',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryRoyalBlue,
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildApprovalsTab(isArabic),
                    _buildStudentsCohortTab(isArabic),
                    _buildCohortInsightsTab(isArabic),
                    const SemesterTimetableManagerView(isAdvisor: true),
                    const StaffStudentDirectory(),
                  ],
                ),
              ),
            ),
    );
  }

  void _showReviewPetitionDialog(AcademicPetition petition, bool isArabic) {
    final feedbackCtrl = TextEditingController(text: petition.advisorFeedback ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.gavel_rounded, color: AppColors.primaryRoyalBlue),
            const SizedBox(width: 8),
            Text(isArabic ? 'البت في الالتماس الأكاديمي' : 'Review Petition'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${isArabic ? "الطالب:" : "Student:"} ${petition.studentName} (${petition.studentId})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 4),
            Text('${isArabic ? "نوع الطلب:" : "Category:"} ${isArabic ? petition.typeTitleAr() : petition.typeTitleEn()} • ${petition.courseCode}', style: const TextStyle(fontSize: 12, color: AppColors.primaryRoyalBlue)),
            const SizedBox(height: 8),
            Text('${isArabic ? "مبررات الطالب:" : "Student Reason:"}\n${petition.reason}', style: const TextStyle(fontSize: 12, height: 1.35)),
            const SizedBox(height: 12),
            TextField(
              controller: feedbackCtrl,
              decoration: InputDecoration(
                labelText: isArabic ? 'ملاحظات المرشد / سبب القرار (اختياري)' : 'Advisor Feedback (Optional)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.destructiveRed),
            onPressed: () async {
              Navigator.pop(ctx);
              await AcademicPetitionsService.instance.reviewPetition(
                petitionId: petition.id,
                status: 'rejected',
                feedback: feedbackCtrl.text.trim(),
                reviewerRole: isArabic ? 'المرشد الأكاديمي' : 'Academic Advisor',
              );
              await _loadPetitions();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(isArabic ? 'تم رفض الالتماس وإخطار الطالب' : 'Petition rejected')),
                );
              }
            },
            child: Text(isArabic ? 'رفض الالتماس ❌' : 'Reject ❌'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldGreen),
            onPressed: () async {
              Navigator.pop(ctx);
              await AcademicPetitionsService.instance.reviewPetition(
                petitionId: petition.id,
                status: 'approved',
                feedback: feedbackCtrl.text.trim(),
                reviewerRole: isArabic ? 'المرشد الأكاديمي' : 'Academic Advisor',
              );
              await _loadPetitions();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isArabic ? 'تم اعتماد وقبول الالتماس بنجاح ✅' : 'Petition approved successfully ✅'),
                    backgroundColor: AppColors.emeraldGreen,
                  ),
                );
              }
            },
            child: Text(isArabic ? 'قبول واعتماد ✅' : 'Approve ✅', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildPetitionsSection(bool isArabic) {
    final pendingPetitions = _petitions.where((p) => p.status == 'pending').toList();
    if (pendingPetitions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.gavel_rounded, color: AppColors.primaryRoyalBlue, size: 20),
                const SizedBox(width: 8),
                Text(
                  isArabic ? 'التماسات وتظلمات الطلاب الواردة (${pendingPetitions.length})' : 'Student Petitions & Grievances (${pendingPetitions.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textMain),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final petition in pendingPetitions) ...[
          Card(
            elevation: 0.5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF93C5FD)),
            ),
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${petition.studentName} (${petition.studentId})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isArabic ? petition.typeTitleAr() : petition.typeTitleEn(),
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${isArabic ? "المقرر:" : "Course:"} ${petition.courseCode}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.primaryRoyalBlue, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    petition.reason,
                    style: const TextStyle(fontSize: 12, height: 1.35),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.destructiveRed,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        ),
                        onPressed: () => _showReviewPetitionDialog(petition, isArabic),
                        icon: const Icon(Icons.close, size: 14),
                        label: Text(isArabic ? 'رفض' : 'Reject', style: const TextStyle(fontSize: 11)),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.emeraldGreen,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        onPressed: () => _showReviewPetitionDialog(petition, isArabic),
                        icon: const Icon(Icons.check, size: 14),
                        label: Text(isArabic ? 'مراجعة وقبول' : 'Review & Approve', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildApprovalsTab(bool isArabic) {
    final pendingPetitions = _petitions.where((p) => p.status == 'pending').toList();
    final pending = _realStudents.where(_canReview).toList()
          ..sort(
            (a, b) => (a['submission']?['occurred_at'] ?? 'z')
                .toString()
                .compareTo((b['submission']?['occurred_at'] ?? 'z').toString()),
          );

    if (pending.isEmpty && pendingPetitions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFEFF6FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.checklist_rtl_rounded,
                  size: 48,
                  color: AppColors.primaryRoyalBlue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isArabic
                    ? 'لا توجد طلبات تسجيل مواد معلقة حالياً'
                    : 'No Pending Course Registrations',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isArabic
                    ? 'طلبات التسجيل المعلقة لطلاب الفرقة الثانية فأعلى تظهر هنا بعد إرسال الطالب تسجيله لاعتماد المرشد.'
                    : 'Pending registrations from year-two-and-above students appear here once they submit for Adviser approval.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryRoyalBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () => _showAddStudentModal(isArabic),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(
                  isArabic ? 'إضافة طالب' : 'Add Student',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      children: [
        _buildPetitionsSection(isArabic),
        // Summary Header Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryNavyDeep, AppColors.primaryRoyalBlue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isArabic
                        ? 'مراجعة واعتماد الساعات المعتمدة'
                        : 'Credit Hours Approval Desk',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_realStudents.length} طلاب مسجلين',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isArabic
                    ? 'تظهر هنا الحسابات الحقيقية للطلاب المسجلين في التطبيق لمراجعة موادهم واعتماد تسجيلهم.'
                    : 'Real registered student accounts appear here for academic course verification.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text(
          isArabic
              ? 'طلبات التسجيل الأكاديمي الحقيقية:'
              : 'Live Student Registration Clearances:',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: AppColors.textMain,
          ),
        ),
        const SizedBox(height: 10),

        ...pending.map((req) {
          final isApproved =
              RegistrationPolicy.statusFromText(req['status']) ==
              RegistrationStatus.approved;
          final isWarning = req['warning'] == true;
          final List<dynamic> courses = (req['courses'] as List?) ?? [];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isWarning
                    ? AppColors.warningAmber.withValues(alpha: 0.5)
                    : isApproved
                    ? const Color(0xFFBBF7D0)
                    : AppColors.borderSubtle,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => StudentRecordScreen(student: req),
                      ),
                    );
                  },
                  icon: const Icon(Icons.folder_shared_outlined),
                  label: Text(
                    isArabic ? 'فتح السجل الأكاديمي والإنذارات' : 'Open Record & Warnings',
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        req['name'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isApproved
                            ? const Color(0xFFF0FDF4)
                            : isWarning
                            ? const Color(0xFFFFFBEB)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        req['submission']?['kind'] == 'Resubmitted' &&
                                req['status'] == 'pending_adviser'
                            ? (isArabic ? 'أعيد إرساله' : 'Resubmitted')
                            : req['status'] ?? 'pending_adviser',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isApproved
                              ? const Color(0xFF166534)
                              : isWarning
                              ? const Color(0xFFB45309)
                              : AppColors.primaryRoyalBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${req['major']} • كود: ${req['id']} • GPA: ${(req['gpa'] as num?)?.toStringAsFixed(2) ?? "0.00"} • ${req['level']}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),

                // Courses chips
                if (courses.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: courses.map((c) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          c.toString(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryNavyDeep,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      isArabic
                          ? 'لم يقم الطالب باختيار مواد الترم بعد'
                          : 'No term courses selected yet',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),

                // Action buttons: review actions only for a year-2+
                // pending registration.
                if (_canReview(req))
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: AppColors.warningAmber,
                            ),
                            foregroundColor: const Color(0xFFB45309),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: () => _requestRevision(req, isArabic),
                          child: Text(
                            isArabic ? 'طلب تعديل المواد' : 'Request Edit',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emeraldGreen,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: () => _approveRegistration(req, isArabic),
                          child: Text(
                            isArabic ? 'اعتماد التسجيل ✅' : 'Approve ✅',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    isArabic
                        ? 'تم اعتماد ساعات هذا الطالب بنجاح 🟢'
                        : 'Cleared by Academic Advisor 🟢',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF166534),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStudentsCohortTab(bool isArabic) {
    if (_realStudents.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFEFF6FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.people_outline_rounded,
                  size: 48,
                  color: AppColors.primaryRoyalBlue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isArabic
                    ? 'لا يوجد طلاب مسجلين حتى الآن'
                    : 'No Students Enrolled Yet',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isArabic
                    ? 'عندما يسجل أي طالب في التطبيق ستظهر بياناته هنا تلقائياً، أو يمكنك إضافة طالب جديد مباشرة من الزر أدناه.'
                    : 'As soon as students sign up, their profiles will appear here, or you can add a new student directly below.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryRoyalBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () => _showAddStudentModal(isArabic),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(
                  isArabic ? 'إضافة طالب جديد الآن' : 'Add First Student Now',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = _realStudents.where((st) {
      final q = _searchQuery.toLowerCase();
      return (st['name'] ?? '').toString().toLowerCase().contains(q) ||
          (st['id'] ?? '').toString().contains(q) ||
          (st['major'] ?? '').toString().toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        // Search bar & Add Button
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'بحث بالاسم، كود الطالب، أو القسم...'
                        : 'Search student by name, ID, major...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryRoyalBlue,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _showAddStudentModal(isArabic),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: Text(isArabic ? 'إضافة' : 'Add'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
            itemCount: filtered.length,
            itemBuilder: (ctx, i) {
              final st = filtered[i];
              final hasWarning = st['warning'] == true;
              final double gpa = (st['gpa'] as num?)?.toDouble() ?? 0.0;

              return Card(
                elevation: 0.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: hasWarning
                        ? const Color(0xFFFCA5A5)
                        : AppColors.borderSubtle,
                  ),
                ),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: hasWarning
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFEFF6FF),
                        child: Text(
                          (st['name'] ?? 'S').toString().substring(0, 1),
                          style: TextStyle(
                            color: hasWarning
                                ? AppColors.destructiveRed
                                : AppColors.primaryRoyalBlue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              st['name'] ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${st['major']} • كود: ${st['id']} • ${st['level']}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  'GPA: ${gpa.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: gpa > 0.0 && gpa < 2.0
                                        ? AppColors.destructiveRed
                                        : const Color(0xFF166534),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  (isArabic ? 'الحضور: ' : 'Attendance: ') +
                                      (st['attendance'] ?? '—').toString(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: hasWarning
                                        ? AppColors.destructiveRed
                                        : AppColors.textMuted,
                                    fontWeight: hasWarning
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (List<Map<String, dynamic>>.from(
                        st['courseAttendance'] ?? [],
                      ).any(
                        (r) {
                          final limit = (r['warning_at_absences'] as num?)?.toInt();
                          final held = (r['held'] as num?)?.toInt() ?? 0;
                          final attended = (r['attended'] as num?)?.toInt() ?? 0;
                          return limit != null && (limit - held + attended <= 1);
                        },
                      ))
                        IconButton(
                          icon: const Icon(
                            Icons.warning_amber,
                            color: Colors.deepOrange,
                          ),
                          tooltip: isArabic
                              ? 'متابعة الحضور'
                              : 'Review attendance',
                          onPressed: () => _showGuidanceModal(st, isArabic),
                        ),
                      IconButton(
                        icon: const Icon(
                          Icons.folder_shared_outlined,
                          color: AppColors.primaryRoyalBlue,
                        ),
                        tooltip: isArabic
                            ? 'فتح السجل والإنذارات'
                            : 'Open Dossier & Warnings',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => StudentRecordScreen(student: st),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.rate_review_outlined,
                          color: AppColors.primaryRoyalBlue,
                        ),
                        tooltip: isArabic ? 'إرسال توجيه' : 'Send Guidance',
                        onPressed: () => _showGuidanceModal(st, isArabic),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.destructiveRed,
                          size: 20,
                        ),
                        tooltip: isArabic ? 'حذف الطالب' : 'Delete Student',
                        onPressed: () => _confirmDeleteStudent(st, isArabic),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCohortInsightsTab(bool isArabic) {
    final totalCount = _realStudents.length;
    final warningCount = _realStudents
        .where((s) => s['warning'] == true)
        .length;
    final graduatingCount = _realStudents
        .where((s) => (s['level'] ?? '').toString().contains('4'))
        .length;

    double avgGpa = 0.0;
    if (totalCount > 0) {
      final totalGpa = _realStudents.fold<double>(
        0.0,
        (acc, s) => acc + ((s['gpa'] as num?)?.toDouble() ?? 0.0),
      );
      avgGpa = totalGpa / totalCount;
    }

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      children: [
        // Metric Cards Grid reflecting real students
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: isArabic ? 'الطلاب الفعليين' : 'Total Students',
                value: '$totalCount طالب',
                icon: Icons.groups_rounded,
                color: AppColors.primaryRoyalBlue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricTile(
                title: isArabic ? 'إنذارات أكاديمية' : 'Probation Warnings',
                value: '$warningCount',
                icon: Icons.warning_amber_rounded,
                color: warningCount > 0
                    ? AppColors.destructiveRed
                    : AppColors.emeraldGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: isArabic ? 'متوسط الـ GPA الفعلي' : 'Cohort Avg GPA',
                value: avgGpa > 0.0 ? avgGpa.toStringAsFixed(2) : '0.00',
                icon: Icons.trending_up_rounded,
                color: AppColors.emeraldGreen,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricTile(
                title: isArabic ? 'مشاريع التخرج' : 'Graduating Students',
                value: '$graduatingCount',
                icon: Icons.workspace_premium_rounded,
                color: const Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        Text(
          isArabic ? 'الحالة الأكاديمية للطلاب' : 'Academic standing',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: AppColors.textMain,
          ),
        ),
        const SizedBox(height: 10),

        if (totalCount == 0)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              isArabic
                  ? 'لا توجد سجلات تسجيل لطلاب معيّنين لك حتى الآن.'
                  : 'No assigned students with registration records yet.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
          )
        else ...[
          _buildInsightTile(
            icon: Icons.auto_awesome_rounded,
            color: const Color(0xFF8B5CF6),
            title: isArabic
                ? 'حالة مؤشر الإنذار المبكر'
                : 'Early Warning Status',
            desc: isArabic
                ? (warningCount == 0
                      ? 'ممتاز! جميع الطلاب المسجلين حالياً في حالة أكاديمية آمنة (Good Standing).'
                      : 'يوجد $warningCount طالب بحاجة إلى جلسة إرشاد وتخفيض الساعات المعتمدة.')
                : (warningCount == 0
                      ? 'Excellent! All enrolled students are in Good Standing.'
                      : '$warningCount student(s) require load reduction counseling.'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryNavyDeep,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isArabic
                        ? 'جاري إعداد وتصدير تقرير الإرشاد الأكاديمي الرسمي...'
                        : 'Generating official academic advising report PDF...',
                  ),
                ),
              );
              await OfficialAdvisorReportGenerator.generateAndExportPdf(
                students: _realStudents,
                isArabic: isArabic,
              );
            },
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: Text(
              isArabic
                  ? 'تصدير التقرير الرسمي المعتمد للكلية (PDF)'
                  : 'Export Official Clearance Report (PDF)',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightTile({
    required IconData icon,
    required Color color,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
