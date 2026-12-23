import '../../../staff/presentation/staff_student_directory.dart';
import '../../../staff/presentation/student_record_screen.dart';
import '../widgets/college_analytics_dss_view.dart';
import '../widgets/admin_plans_exams_editor.dart';
import '../../../timetable/presentation/widgets/semester_timetable_manager_view.dart';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/backup/local_backup_service.dart';
import '../../../../core/catalog/course_catalog_search.dart';
import '../../../../core/export/csv_export.dart';
import '../../../../core/import/csv_import.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/registration/registration_policy.dart';
import '../../../../shared/widgets/csv_import_dialog.dart';
import '../../../../core/models/academic_petition.dart';
import '../../../../core/services/academic_petitions_service.dart';
import '../../../../core/services/university_database_service.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../../auth/data/auth_service.dart';
import '../../../../core/utils/friendly_error.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, bool> _openSections = {};
  String _courseSearch = '';
  String? _courseDepartment;
  String? _courseCategory;
  int? _courseYear;
  int? _courseSemester;
  List<Map<String, dynamic>> _realStudents = [];
  List<AcademicPetition> _petitions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
    for (int i = 0; i < AcademixCoursesCatalog.allCourses.length; i++) {
      _openSections[AcademixCoursesCatalog.allCourses[i].code] = true;
    }
    AcademicPetitionsService.petitionsNotifier.addListener(_onPetitionsUpdated);
    _loadData();
  }

  void _onPetitionsUpdated() {
    if (mounted) _loadPetitions();
  }

  Future<void> _loadPetitions() async {
    try {
      final list = await AcademicPetitionsService.instance.getAllPetitions();
      if (mounted) setState(() => _petitions = list);
    } catch (_) {}
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final students = await UniversityDatabaseService.instance
          .getAllStudents();
      final savedSections = await UniversityDatabaseService.instance
          .getCourseSectionStatuses();
      final petitions = await AcademicPetitionsService.instance
          .getAllPetitions();
      if (mounted) {
        setState(() {
          _realStudents = students;
          _petitions = petitions;
          for (final entry in savedSections.entries) {
            _openSections[entry.key] = entry.value;
          }
        });
      }
    } catch (error, stack) {
      AppLogger.warning('admin.loadStudents', error, stack);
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

  void _confirmResetData(bool isArabic) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.destructiveRed,
            ),
            const SizedBox(width: 8),
            Text(isArabic ? 'تأكيد تصفير البيانات' : 'Confirm Data Reset'),
          ],
        ),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من تصفير كافة بيانات الطلاب المسجلين والبدء بسجل فارغ تماماً؟'
              : 'Are you sure you want to zero and clear all enrolled student data?',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructiveRed,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await UniversityDatabaseService.instance.resetAllData();
              await _loadData();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isArabic
                        ? 'تم تصفير كافة البيانات والبدء بسجل فارغ 🟢'
                        : 'All data cleared and reset to zero 🟢',
                  ),
                  backgroundColor: AppColors.accentTeal,
                ),
              );
            },
            child: Text(
              isArabic ? 'تصفير الآن' : 'Zero All Data',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    AcademicPetitionsService.petitionsNotifier.removeListener(
      _onPetitionsUpdated,
    );
    _tabController.dispose();
    super.dispose();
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
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.admin_panel_settings_rounded,
                color: AppColors.destructiveRed,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                isArabic ? 'لوحة تحكم الكلية (Admin)' : 'Admin College Control',
                overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          // Refresh Button
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.primaryRoyalBlue,
            ),
            tooltip: isArabic ? 'تحديث' : 'Refresh',
            onPressed: _loadData,
          ),
          TextButton.icon(
            icon: const Icon(
              Icons.logout_rounded,
              color: AppColors.destructiveRed,
              size: 18,
            ),
            label: Text(
              isArabic ? 'تسجيل الخروج' : 'Sign Out',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.destructiveRed,
              ),
            ),
            onPressed: () async {
              await AuthService().signOut();
              if (!context.mounted) return;
              context.read<AcademicProfileCubit>().resetProfile();
              if (context.mounted) context.go('/login');
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.primaryRoyalBlue,
            ),
            onSelected: (value) {
              if (value == 'timetable') {
                _tabController.animateTo(4);
              } else if (value == 'zero') {
                _confirmResetData(isArabic);
              } else if (value == 'student') {
                context.go('/analytics');
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'timetable',
                child: Text(
                  isArabic ? 'الجدول الدراسي الفصلي' : 'Semester Timetable',
                ),
              ),
              PopupMenuItem(
                value: 'student',
                child: Text(isArabic ? 'واجهة الطالب' : 'Student View'),
              ),
              PopupMenuItem(
                value: 'zero',
                child: Text(
                  isArabic ? 'تصفير كافة البيانات' : 'Zero Data',
                  style: const TextStyle(color: AppColors.destructiveRed),
                ),
              ),
            ],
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
              icon: const Icon(Icons.analytics_outlined, size: 18),
              text: isArabic ? 'إحصائيات الكلية' : 'College Analytics',
            ),
            Tab(
              icon: const Icon(Icons.troubleshoot_rounded, size: 18),
              text: isArabic
                  ? 'دعم القرار والتعثر (DSS)'
                  : 'DSS & Risk Analytics',
            ),
            Tab(
              icon: const Icon(Icons.people_alt_outlined, size: 18),
              text: isArabic ? 'دليل وسجلات الطلاب' : 'All Students & Dossiers',
            ),
            Tab(
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              text: isArabic ? 'الشعب والمواد' : 'Course Sections',
            ),
            Tab(
              icon: const Icon(Icons.calendar_month_rounded, size: 18),
              text: isArabic ? 'الجدول الدراسي الفصلي' : 'Semester Timetable',
            ),
            Tab(
              icon: const Icon(Icons.edit_calendar_outlined, size: 18),
              text: isArabic ? 'الخطط والامتحانات' : 'Plans & Exams',
            ),
            Tab(
              icon: const Icon(Icons.gavel_rounded, size: 18),
              text: isArabic
                  ? 'الالتماسات (${_petitions.where((p) => p.status == 'pending').length})'
                  : 'Petitions (${_petitions.where((p) => p.status == 'pending').length})',
            ),
            Tab(
              icon: const Icon(Icons.badge_outlined, size: 18),
              text: isArabic ? 'الكادر والأكواد' : 'Faculty Passcodes',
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
          : TabBarView(
              controller: _tabController,
              children: [
                _buildAnalyticsTab(isArabic),
                CollegeAnalyticsDssView(students: _realStudents),
                StaffStudentDirectory(
                  onAdminRegisterFirstYear: (student) =>
                      _showAdminRegisterFirstYear(student, isArabic),
                  onAdminOverride: (student) =>
                      _showAdminOverride(student, isArabic),
                  onAssignAdviser: (student) =>
                      _showAssignAdviser(student, isArabic),
                ),
                _buildCourseSectionsTab(isArabic),
                const SemesterTimetableManagerView(isAdvisor: false),
                AdminPlansExamsEditor(isArabic: isArabic),
                _buildPetitionsTab(isArabic),
                _buildFacultyManagementTab(isArabic),
              ],
            ),
    );
  }

  int _studentYear(Map<String, dynamic> student) =>
      RegistrationPolicy.yearLevelFromText(
        student['level'] ?? student['academicYear'],
      );

  RegistrationStatus _studentStatus(Map<String, dynamic> student) =>
      RegistrationPolicy.statusFromText(student['status']);

  int _studentSemester(Map<String, dynamic> student) {
    final raw = student['currentSemesterNumber'] ?? student['semester'] ?? 1;
    final value = raw is num ? raw.toInt() : int.tryParse('$raw') ?? 1;
    return value == 2 ? 2 : 1;
  }

  String _studentMajor(Map<String, dynamic> student) {
    final major = (student['major'] ?? 'MIS').toString();
    const known = [
      'MIS',
      'E-Commerce',
      'Management',
      'Marketing',
      'Accounting',
      'Finance',
    ];
    for (final name in known) {
      if (major.contains(name)) return name;
    }
    return 'MIS';
  }

  String? _studentMinor(Map<String, dynamic> student) {
    final minor = (student['minor'] ?? student['minorDepartment'] ?? '')
        .toString();
    for (final name in ['BIS', 'MIS', 'Finance']) {
      if (minor.contains(name)) return name;
    }
    return null;
  }

  Future<void> _showAdminRegisterFirstYear(
    Map<String, dynamic> student,
    bool isArabic,
  ) async {
    var semester = _studentSemester(student);
    var selected = AcademixCoursesCatalog.getCoursesForSemester(
      year: 1,
      semester: semester,
      major: _studentMajor(student),
      minor: _studentMinor(student),
    ).map((c) => c.code).toSet();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) {
          final courses = AcademixCoursesCatalog.getCoursesForSemester(
            year: 1,
            semester: semester,
            major: _studentMajor(student),
            minor: _studentMinor(student),
          );
          return AlertDialog(
            title: Text(
              isArabic
                  ? 'تسجيل مقررات الفرقة الأولى'
                  : 'Register first-year courses',
            ),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic
                      ? 'الإدارة تسجل مقررات ${student['name'] ?? ''}، وبعد الحفظ يصبح التسجيل نهائيًا (admin_registered) للعرض فقط عند الطالب والمرشد.'
                      : 'Admin registers courses for ${student['name'] ?? ''}; saving finalises the record (admin_registered), view-only for student and Adviser.',
                  style: const TextStyle(fontSize: 12, height: 1.45),
                ),
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(
                      value: 1,
                      label: Text(isArabic ? 'الترم الأول' : 'Semester 1'),
                    ),
                    ButtonSegment(
                      value: 2,
                      label: Text(isArabic ? 'الترم الثاني' : 'Semester 2'),
                    ),
                  ],
                  selected: {semester},
                  onSelectionChanged: (values) {
                    change(() {
                      semester = values.first;
                      selected = AcademixCoursesCatalog.getCoursesForSemester(
                        year: 1,
                        semester: semester,
                        major: _studentMajor(student),
                        minor: _studentMinor(student),
                      ).map((c) => c.code).toSet();
                    });
                  },
                ),
                const SizedBox(height: 8),
                for (final course in courses)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: selected.contains(course.code),
                    title: Text(
                      course.localizedName(isArabic),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    subtitle: Text(
                      '${course.code} • ${course.credits} Cr',
                      style: const TextStyle(fontSize: 11),
                    ),
                    onChanged: (value) {
                      change(() {
                        if (value == true) {
                          selected.add(course.code);
                        } else {
                          selected.remove(course.code);
                        }
                      });
                    },
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(isArabic ? 'إلغاء' : 'Cancel'),
              ),
              FilledButton(
                onPressed: selected.isEmpty
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: Text(isArabic ? 'تسجيل نهائي' : 'Register'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await UniversityDatabaseService.instance.adminRegisterFirstYear(
        student: student,
        courseCodes: selected.toList()..sort(),
      );
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم تسجيل مقررات الفرقة الأولى نهائيًا 🟢'
                : 'First-year courses registered 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  Future<void> _showAdminOverride(
    Map<String, dynamic> student,
    bool isArabic,
  ) async {
    final year = _studentYear(student);
    final pool = <String, String>{};
    if (year <= 1) {
      for (final semester in [1, 2]) {
        for (final course in AcademixCoursesCatalog.getCoursesForSemester(
          year: 1,
          semester: semester,
          major: _studentMajor(student),
          minor: _studentMinor(student),
        )) {
          pool[course.code] = course.localizedName(isArabic);
        }
      }
    } else {
      for (final course in AcademixCoursesCatalog.getCoursesForSemester(
        year: year,
        semester: _studentSemester(student),
        major: _studentMajor(student),
        minor: _studentMinor(student),
      )) {
        pool[course.code] = course.localizedName(isArabic);
      }
    }
    final existing = student['courses'] is List
        ? List<String>.from(student['courses'] as List)
        : <String>[];
    for (final code in existing) {
      pool.putIfAbsent(code, () => code);
    }
    final selected = existing.toSet();
    var reason = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => AlertDialog(
          title: Text(
            isArabic
                ? 'تجاوز إداري موثق لتسجيل مقفل'
                : 'Documented Admin override',
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic
                    ? 'التسجيل الحالي (${student['status'] ?? ''}) مقفل. التجاوز يغيّر المقررات ويُسجَّل في سجل التدقيق مع السبب، ويظل التسجيل مقفلًا بعدها.'
                    : 'This registration (${student['status'] ?? ''}) is locked. The override changes its courses, is audit-logged with the reason, and stays locked afterwards.',
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 8),
              for (final entry in pool.entries)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: selected.contains(entry.key),
                  title: Text(
                    entry.value,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  subtitle: Text(
                    entry.key,
                    style: const TextStyle(fontSize: 11),
                  ),
                  onChanged: (value) {
                    change(() {
                      if (value == true) {
                        selected.add(entry.key);
                      } else {
                        selected.remove(entry.key);
                      }
                    });
                  },
                ),
              const SizedBox(height: 8),
              TextField(
                maxLength: 1000,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'سبب التجاوز (إلزامي وموثق)'
                      : 'Override reason (required, audit-logged)',
                ),
                onChanged: (value) => change(() => reason = value.trim()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: selected.isEmpty || reason.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(isArabic ? 'تنفيذ التجاوز' : 'Apply override'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await UniversityDatabaseService.instance.adminOverrideRegistration(
        student: student,
        courseCodes: selected.toList()..sort(),
        reason: reason,
      );
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم تنفيذ التجاوز الموثق 🟢'
                : 'Documented override applied 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  Future<void> _showAssignAdviser(
    Map<String, dynamic> student,
    bool isArabic,
  ) async {
    final advisors =
        await UniversityDatabaseService.instance.getAvailableAdvisors();
    if (!mounted) return;
    var adviser = (student['advisor'] ?? '').toString();
    String? adviserOwner = student['advisorOwner']?.toString();
    final nameCtrl = TextEditingController(text: adviser);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => AlertDialog(
          title: Text(isArabic ? 'تعيين المرشد الأكاديمي' : 'Assign Adviser'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic
                    ? 'الطالب: ${student['name'] ?? ''}. اختر المرشد المسجل لربط الصلاحيات على الخادم.'
                    : 'Student: ${student['name'] ?? ''}. Select a registered advisor to link server permissions.',
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 12),
              if (advisors.isNotEmpty) ...[
                DropdownButtonFormField<String?>(
                  initialValue:
                      advisors.any((a) => a['id']?.toString() == adviserOwner)
                      ? adviserOwner
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: isArabic
                        ? 'حساب المرشد (Supabase)'
                        : 'Advisor Account',
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        isArabic ? 'بدون تعيين' : 'Unassigned',
                      ),
                    ),
                    for (final adv in advisors)
                      DropdownMenuItem<String?>(
                        value: adv['id']?.toString(),
                        child: Text(
                          '${adv['full_name']} (${adv['email']})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    change(() {
                      adviserOwner = value;
                      if (value == null) {
                        adviser = '';
                        nameCtrl.text = '';
                      } else {
                        final found = advisors.firstWhere(
                          (a) => a['id']?.toString() == value,
                          orElse: () => {},
                        );
                        adviser = (found['full_name'] ?? '').toString();
                        nameCtrl.text = adviser;
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: isArabic ? 'اسم المرشد (Adviser)' : 'Adviser name',
                ),
                onChanged: (value) => adviser = value,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isArabic ? 'حفظ التعيين' : 'Save assignment'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    if (confirmed != true || !mounted) return;
    try {
      await UniversityDatabaseService.instance.assignAdviser(
        student: student,
        adviserName: adviser,
        adviserOwner: adviserOwner,
      );
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم حفظ تعيين المرشد وتوثيقه في سجل التدقيق 🟢'
                : 'Adviser assignment saved and audit-logged 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (error, stack) {
      AppLogger.error('admin.assignAdviser', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  Future<void> _exportStudentsCsv(bool isArabic) async {
    try {
      final saved = await saveCsvFile(
        fileName: 'academix-students.csv',
        csv: CsvExport.studentsReport(_realStudents),
      );
      if (!mounted || !saved) return;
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
      AppLogger.error('admin.exportStudents', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  Future<void> _exportAuditCsv(bool isArabic) async {
    try {
      final events = await UniversityDatabaseService.instance
          .getRegistrationAuditEvents();
      final saved = await saveCsvFile(
        fileName: 'academix-audit-log.csv',
        csv: CsvExport.auditReport(events),
      );
      if (!mounted || !saved) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم تصدير سجل التدقيق CSV (${events.length} حدث) 🟢'
                : 'Audit CSV exported (${events.length} events) 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (error, stack) {
      AppLogger.error('admin.exportAudit', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  Future<void> _importAttendanceCsv(bool isArabic) async {
    await showCsvImportDialog<AttendanceImportRow>(
      context: context,
      arabic: isArabic,
      title: isArabic ? 'استيراد الحضور CSV' : 'Import attendance CSV',
      formatHint: isArabic
          ? 'الأعمدة المطلوبة: student_id,course_code,held,attended ويمكن إضافة warning_at_absences. هتشوف معاينة والأخطاء قبل الحفظ، وأي خطأ يمنع الاستيراد.'
          : 'Required columns: student_id,course_code,held,attended; warning_at_absences is optional. You will preview rows and errors before saving; any error blocks the import.',
      parse: CsvImport.parseAttendance,
      describeRow: (row) =>
          '${row.studentId} • ${row.courseCode} • ${row.attended}/${row.held}',
      onConfirm: (rows) async {
        await UniversityDatabaseService.instance.importAttendance(rows);
        await _loadData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم استيراد ${rows.length} صف حضور 🟢'
                  : 'Imported ${rows.length} attendance row(s) 🟢',
            ),
            backgroundColor: AppColors.accentTeal,
          ),
        );
      },
    );
  }

  Future<void> _exportLocalBackup(bool isArabic) async {
    try {
      const backup = LocalBackupService();
      final json = await backup.exportJson();
      final uri = await FilePicker.saveFile(
        fileName: 'academix-local-backup.json',
        bytes: utf8.encode(json),
        mimeType: 'application/json',
      );
      if (!mounted || uri == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم تصدير النسخة الاحتياطية المحلية 🟢'
                : 'Local backup exported 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (error, stack) {
      AppLogger.error('admin.exportBackup', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  Future<void> _restoreLocalBackup(bool isArabic) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty || !mounted) return;
      final bytes = await files.first.xFile.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        throw const FormatException('Backup file is larger than 10 MB.');
      }
      final source = utf8.decode(bytes);
      const backup = LocalBackupService();
      final keyCount = backup.previewKeyCount(source);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(isArabic ? 'استعادة نسخة احتياطية' : 'Restore backup'),
          content: Text(
            isArabic
                ? 'الملف صالح ويحتوي $keyCount مجموعة بيانات محلية. الاستعادة هتكتب فوق البيانات المحلية الحالية بنفس المفاتيح. أكمل؟'
                : 'The file is valid and contains $keyCount local data set(s). Restoring overwrites current local data for those keys. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isArabic ? 'استعادة الآن' : 'Restore now'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final restored = await backup.restoreJson(source);
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تمت استعادة $restored مجموعة بيانات محلية 🟢'
                : 'Restored $restored local data set(s) 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    } catch (error, stack) {
      AppLogger.error('admin.restoreBackup', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }

  Widget _buildAdminDataActions(bool isArabic) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => _importAttendanceCsv(isArabic),
          icon: const Icon(Icons.upload_file_outlined, size: 16),
          label: Text(isArabic ? 'استيراد حضور CSV' : 'Import attendance CSV'),
        ),
        OutlinedButton.icon(
          onPressed: () => _exportStudentsCsv(isArabic),
          icon: const Icon(Icons.download_outlined, size: 16),
          label: Text(isArabic ? 'تصدير الطلاب CSV' : 'Export students CSV'),
        ),
        OutlinedButton.icon(
          onPressed: () => _exportLocalBackup(isArabic),
          icon: const Icon(Icons.backup_outlined, size: 16),
          label: Text(isArabic ? 'نسخة احتياطية محلية' : 'Local backup'),
        ),
        OutlinedButton.icon(
          onPressed: () => _restoreLocalBackup(isArabic),
          icon: const Icon(Icons.restore_outlined, size: 16),
          label: Text(isArabic ? 'استعادة نسخة' : 'Restore backup'),
        ),
        OutlinedButton.icon(
          onPressed: () => _exportAuditCsv(isArabic),
          icon: const Icon(Icons.fact_check_outlined, size: 16),
          label: Text(isArabic ? 'تصدير سجل التدقيق CSV' : 'Export audit CSV'),
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab(bool isArabic) {
    final totalStudents = _realStudents.length;
    final passingStudents = _realStudents
        .where((s) => ((s['gpa'] as num?)?.toDouble() ?? 0.0) >= 2.0)
        .length;
    final passRate = totalStudents > 0
        ? ((passingStudents / totalStudents) * 100).toStringAsFixed(1)
        : '0.0';
    int countByDept(String key) {
      return _realStudents.where((s) {
        final major = (s['major'] ?? '').toString().toLowerCase();
        return major.contains(key.toLowerCase());
      }).length;
    }

    final misCount = countByDept('mis');
    final ecomCount = countByDept('e-commerce');
    final mgtCount = countByDept('management');
    final accCount = countByDept('accounting');
    final mktCount = countByDept('marketing');
    final finCount = countByDept('finance');

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      children: [
        // Top Banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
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
                        ? 'كلية الإدارة ونظم المعلومات (Academix)'
                        : 'Faculty of Management & BIS',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isArabic ? 'بيانات حية مباشرة' : 'Live Telemetry',
                      style: const TextStyle(
                        color: Color(0xFF86EFAC),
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
                    ? 'إحصائيات الكلية متصلة مباشرة بالطلاب المسجلين فعلياً في التطبيق، وتُحسب تلقائياً من قاعدة البيانات.'
                    : 'College metrics are directly aggregated from real enrolled students in the database.',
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

        _buildAdminDataActions(isArabic),
        const SizedBox(height: 16),

        // Live Key Metrics
        Row(
          children: [
            Expanded(
              child: _buildStatTile(
                title: isArabic ? 'الطلاب الفعليين' : 'Enrolled Students',
                value: '$totalStudents',
                icon: Icons.school_rounded,
                color: AppColors.primaryRoyalBlue,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatTile(
                title: isArabic
                    ? 'طلاب بمعدل ٢ أو أعلى'
                    : 'Students with GPA ≥ 2',
                value: '$passingStudents',
                icon: Icons.people_alt_rounded,
                color: AppColors.emeraldGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildStatTile(
                title: isArabic ? 'مواد اللائحة' : 'Catalog courses',
                value: '${AcademixCoursesCatalog.allCourses.length}',
                icon: Icons.meeting_room_outlined,
                color: const Color(0xFF0284C7),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatTile(
                title: isArabic
                    ? 'نسبة الطلاب بمعدل ٢ أو أعلى'
                    : 'Students with GPA ≥ 2 (%)',
                value: totalStudents > 0 ? '$passRate%' : '—',
                icon: Icons.verified_rounded,
                color: const Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Live Department Distribution
        Text(
          isArabic
              ? 'توزيع الطلاب المسجلين على الأقسام العلمية:'
              : 'Live Student Distribution by Department:',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: AppColors.textMain,
          ),
        ),
        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: totalStudents == 0
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      isArabic
                          ? 'لا يوجد طلاب مسجلين حالياً (0 طالب) - سيبدأ الرسم البياني في التزايد فور تسجيل أول طالب.'
                          : 'Zero students enrolled. Charts will populate dynamically as students sign up.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    _buildDeptBar(
                      'MIS / BIS (نظم معلومات إدارية)',
                      misCount,
                      totalStudents,
                      const Color(0xFF2563EB),
                    ),
                    const SizedBox(height: 12),
                    _buildDeptBar(
                      'E-Commerce (تجارة إلكترونية)',
                      ecomCount,
                      totalStudents,
                      const Color(0xFF0D9488),
                    ),
                    const SizedBox(height: 12),
                    _buildDeptBar(
                      'Business Management (إدارة أعمال)',
                      mgtCount,
                      totalStudents,
                      const Color(0xFFD97706),
                    ),
                    const SizedBox(height: 12),
                    _buildDeptBar(
                      'Accounting (المحاسبة)',
                      accCount,
                      totalStudents,
                      const Color(0xFF4F46E5),
                    ),
                    const SizedBox(height: 12),
                    _buildDeptBar(
                      'Marketing (التسويق)',
                      mktCount,
                      totalStudents,
                      const Color(0xFFDB2777),
                    ),
                    const SizedBox(height: 12),
                    _buildDeptBar(
                      'Finance & Investment (التمويل والاستثمار)',
                      finCount,
                      totalStudents,
                      const Color(0xFF059669),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 20),

        // Students Roster with Academic Warnings and Record Access
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isArabic
                  ? 'سجلات الطلاب والإنذارات الأكاديمية:'
                  : 'Student Roster & Academic Warnings:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
                color: AppColors.textMain,
              ),
            ),
            TextButton.icon(
              onPressed: () => _tabController.animateTo(1),
              icon: const Icon(Icons.search, size: 16),
              label: Text(
                isArabic ? 'فتح الدليل الشامل' : 'Full Directory',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (_realStudents.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Center(
              child: Text(
                isArabic
                    ? 'لا يوجد طلاب مسجلين حالياً'
                    : 'No registered students found',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
          )
        else
          Column(
            children: _realStudents.take(5).map((student) {
              final gpa = (student['gpa'] as num?)?.toDouble() ?? 0.0;
              final isUnderWarning = gpa < 2.0 || student['warning'] == true;
              final courses = student['courses'] is List
                  ? List<String>.from(student['courses'])
                  : <String>[];

              return Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isUnderWarning
                        ? const Color(0xFFFCA5A5)
                        : AppColors.borderSubtle,
                    width: isUnderWarning ? 1.5 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: isUnderWarning
                                      ? const Color(0xFFFEF2F2)
                                      : const Color(0xFFEFF6FF),
                                  child: Icon(
                                    isUnderWarning
                                        ? Icons.warning_rounded
                                        : Icons.person_outline,
                                    size: 18,
                                    color: isUnderWarning
                                        ? AppColors.destructiveRed
                                        : AppColors.primaryRoyalBlue,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    student['name'] ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isUnderWarning
                                  ? const Color(0xFFFEF2F2)
                                  : const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isUnderWarning
                                  ? (isArabic
                                        ? 'خطر رسوب / إنذار ⚠️'
                                        : 'At Risk ⚠️')
                                  : (isArabic
                                        ? 'منتظم 🟢'
                                        : 'Good Standing 🟢'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isUnderWarning
                                    ? AppColors.destructiveRed
                                    : const Color(0xFF166534),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'كود: ${student['id']} • ${student['major']} • ${student['level']} • GPA: ${gpa.toStringAsFixed(2)} • الحضور: ${student['attendance'] ?? "—"} • ${student['status'] ?? 'draft'}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      if (courses.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: courses
                              .map(
                                (c) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSecondary,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    c,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (_studentYear(student) <= 1 &&
                              !RegistrationPolicy.isLocked(
                                _studentStatus(student),
                              ))
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.accentTeal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _showAdminRegisterFirstYear(
                                student,
                                isArabic,
                              ),
                              icon: const Icon(
                                Icons.how_to_reg_outlined,
                                size: 16,
                              ),
                              label: Text(
                                isArabic
                                    ? 'تسجيل مقررات سنة أولى'
                                    : 'Register first-year courses',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (_studentStatus(student) ==
                                  RegistrationStatus.approved ||
                              _studentStatus(student) ==
                                  RegistrationStatus.adminRegistered)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () =>
                                  _showAdminOverride(student, isArabic),
                              icon: const Icon(
                                Icons.lock_open_outlined,
                                size: 16,
                              ),
                              label: Text(
                                isArabic ? 'تجاوز موثق' : 'Documented override',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: isUnderWarning
                                  ? AppColors.destructiveRed
                                  : AppColors.primaryNavyDeep,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      StudentRecordScreen(student: student),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.folder_shared_outlined,
                              size: 16,
                            ),
                            label: Text(
                              isArabic
                                  ? 'فتح السجل الأكاديمي والإنذارات'
                                  : 'Open Record & Warnings',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildDeptBar(String name, int count, int total, Color color) {
    final double pct = total > 0 ? (count / total) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            Text(
              '$count طالب (${(pct * 100).toStringAsFixed(1)}%)',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct,
            backgroundColor: AppColors.surfaceSecondary,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildCourseSectionsTab(bool isArabic) {
    final allCourses = AcademixCoursesCatalog.allCourses;
    final filteredCourses = CourseCatalogSearch.filter(
      allCourses,
      query: _courseSearch,
      department: _courseDepartment,
      category: _courseCategory,
      yearLevel: _courseYear,
      semester: _courseSemester,
    );

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isArabic
                        ? 'إدارة شعب مقررات الكلية'
                        : 'Course Sections Management',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${filteredCourses.length} مادة معروضة',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryRoyalBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                onChanged: (val) => setState(() => _courseSearch = val),
                decoration: InputDecoration(
                  hintText: isArabic
                      ? 'بحث بكود المادة أو اسمها (مثال: CS101 أو قواعد البيانات)...'
                      : 'Search course code or title (e.g. CS101, Database)...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: AppColors.scaffoldBackground,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DropdownButton<String?>(
                    value: _courseDepartment,
                    hint: Text(isArabic ? 'القسم' : 'Department'),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(
                          isArabic ? 'كل الأقسام' : 'All departments',
                        ),
                      ),
                      for (final d in CourseCatalogSearch.departments(
                        allCourses,
                      ))
                        DropdownMenuItem(value: d, child: Text(d)),
                    ],
                    onChanged: (v) => setState(() => _courseDepartment = v),
                  ),
                  DropdownButton<String?>(
                    value: _courseCategory,
                    hint: Text(isArabic ? 'التصنيف' : 'Category'),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(
                          isArabic ? 'كل التصنيفات' : 'All categories',
                        ),
                      ),
                      for (final c in CourseCatalogSearch.categories(
                        allCourses,
                      ))
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => setState(() => _courseCategory = v),
                  ),
                  DropdownButton<int?>(
                    value: _courseYear,
                    hint: Text(isArabic ? 'الفرقة' : 'Year'),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(isArabic ? 'كل الفرق' : 'All years'),
                      ),
                      for (var y = 1; y <= 4; y++)
                        DropdownMenuItem(
                          value: y,
                          child: Text(isArabic ? 'فرقة $y' : 'Year $y'),
                        ),
                    ],
                    onChanged: (v) => setState(() => _courseYear = v),
                  ),
                  DropdownButton<int?>(
                    value: _courseSemester,
                    hint: Text(isArabic ? 'الترم' : 'Semester'),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(isArabic ? 'كل الترمات' : 'All semesters'),
                      ),
                      DropdownMenuItem(
                        value: 1,
                        child: Text(isArabic ? 'ترم أول' : 'Semester 1'),
                      ),
                      DropdownMenuItem(
                        value: 2,
                        child: Text(isArabic ? 'ترم ثانٍ' : 'Semester 2'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _courseSemester = v),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
            itemCount: filteredCourses.length,
            itemBuilder: (ctx, i) {
              final c = filteredCourses[i];
              final isOpen = _openSections[c.code] ?? true;

              return Card(
                elevation: 0.5,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AppColors.borderSubtle),
                ),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  title: Text(
                    '${c.code} - ${isArabic ? c.nameAr : c.nameEn}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    '${c.credits} ساعات معتمدة • ${c.category} ${c.prerequisites.isNotEmpty ? "• متطلب: ${c.prerequisites.join(', ')}" : ""}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isOpen
                            ? (isArabic ? 'مفتوحة 🟢' : 'Open 🟢')
                            : (isArabic ? 'مغلقة 🔴' : 'Closed 🔴'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: isOpen
                              ? const Color(0xFF166534)
                              : AppColors.destructiveRed,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Switch(
                        value: isOpen,
                        activeThumbColor: AppColors.emeraldGreen,
                        onChanged: (val) async {
                          setState(() {
                            _openSections[c.code] = val;
                          });
                          await UniversityDatabaseService.instance
                              .setCourseSectionStatus(c.code, val);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isArabic
                                    ? 'تم ${val ? "فتح" : "إغلاق"} شعبة مادة ${c.code} بنجاح'
                                    : 'Section for ${c.code} has been ${val ? "opened" : "closed"}',
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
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

  Widget _buildPetitionsTab(bool isArabic) {
    if (_petitions.isEmpty) {
      return Center(
        child: Text(
          isArabic ? 'لا توجد التماسات مقدمة حالياً' : 'No petitions submitted yet',
          style: const TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      itemCount: _petitions.length,
      itemBuilder: (ctx, i) {
        final p = _petitions[i];
        final isPending = p.status == 'pending';
        final isApproved = p.status == 'approved';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${p.studentName} (${p.studentId})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        isArabic ? p.statusTitleAr() : p.status.toUpperCase(),
                        style: const TextStyle(fontSize: 11),
                      ),
                      backgroundColor: isApproved
                          ? const Color(0xFFDCFCE7)
                          : isPending
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFFEE2E2),
                    ),
                  ],
                ),
                Text(
                  '${isArabic ? p.typeTitleAr() : p.typeTitleEn()} • ${p.courseCode}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryRoyalBlue,
                  ),
                ),
                const SizedBox(height: 6),
                Text(p.reason, style: const TextStyle(fontSize: 12.5)),
                if (p.advisorFeedback != null &&
                    p.advisorFeedback!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${isArabic ? 'ملاحظات:' : 'Feedback:'} ${p.advisorFeedback}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                if (isPending) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => _reviewPetition(p, 'rejected', isArabic),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.destructiveRed,
                        ),
                        child: Text(isArabic ? 'رفض' : 'Reject'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => _reviewPetition(p, 'approved', isArabic),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.emeraldGreen,
                        ),
                        child: Text(isArabic ? 'اعتماد' : 'Approve'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _reviewPetition(
    AcademicPetition petition,
    String status,
    bool isArabic,
  ) async {
    final feedbackCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          status == 'approved'
              ? (isArabic ? 'اعتماد الالتماس' : 'Approve Petition')
              : (isArabic ? 'رفض الالتماس' : 'Reject Petition'),
        ),
        content: TextField(
          controller: feedbackCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: isArabic ? 'ملاحظات القرار (اختياري)' : 'Decision note',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isArabic ? 'تأكيد' : 'Confirm'),
          ),
        ],
      ),
    );
    final note = feedbackCtrl.text.trim();
    feedbackCtrl.dispose();
    if (ok != true || !mounted) return;
    await AcademicPetitionsService.instance.reviewPetition(
      petitionId: petition.id,
      status: status,
      feedback: note,
      reviewerRole: isArabic ? 'إدارة الكلية (Admin)' : 'College Admin',
    );
    await _loadPetitions();
  }

  Widget _buildFacultyManagementTab(bool isArabic) {
    return ListView(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.key_rounded,
                    color: AppColors.warningAmber,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isArabic
                        ? 'رموز التحقق الأكاديمي الحالية (Faculty Passcodes)'
                        : 'Active Faculty Passcodes',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isArabic
                    ? 'هذه الرموز مخصصة للتوزيع على دكاترة ومعيدي الكلية لتسجيل حساباتهم كمرشدين أو إداريين:'
                    : 'Passcodes for onboarding faculty members as advisors or administrators:',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF78350F),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildPasscodePill(
                    'Advisor (المرشد):',
                    '445566',
                    const Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 10),
                  _buildPasscodePill(
                    'Admin (الأدمن):',
                    '112233',
                    AppColors.destructiveRed,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPasscodePill(String role, String code, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            role,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            code,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile({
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
}
