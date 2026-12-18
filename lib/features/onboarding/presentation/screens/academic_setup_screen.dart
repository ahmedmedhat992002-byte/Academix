import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/registration/registration_policy.dart';
import '../../data/eelu_courses_catalog.dart';
import '../cubit/academic_profile_cubit.dart';

class AcademicSetupScreen extends StatefulWidget {
  const AcademicSetupScreen({super.key, this.reviewCourse, this.replacement});
  final String? reviewCourse;
  final String? replacement;

  @override
  State<AcademicSetupScreen> createState() => _AcademicSetupScreenState();
}

class _AcademicSetupScreenState extends State<AcademicSetupScreen> {
  bool _saving = false;
  late final Set<String> _initialSelection;
  late final int _initialCredits;
  Future<void> _finish() async {
    if (_saving) return;
    _saving = true;
    try {
      _savePersonalInfo();
      await context.read<AcademicProfileCubit>().completeSetup();
      if (mounted) context.go('/analytics');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      _saving = false;
    }
  }

  int _currentStep = 0;

  late TextEditingController _nameController;
  late TextEditingController _idController;
  late TextEditingController _advisorController;
  String _selectedYear = 'Freshman (Year 1)';
  int _selectedSemesterNumber =
      1; // 1 (Fall / الترم الأول) or 2 (Spring / الترم الثاني)
  String _selectedMajor = 'MIS';
  String _selectedMinor = 'Management';
  String _activeCategoryFilter = 'All';
  bool _showOnlyPreviousInStep2 = true; // Filter Step 2 by earlier semesters

  final List<String> _gradeOptions = [
    'A+',
    'A',
    'B+',
    'B',
    'C+',
    'C',
    'D+',
    'D',
    'F',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.reviewCourse != null) _currentStep = 2;
    final cubitState = context.read<AcademicProfileCubit>().state;
    _initialSelection = Set.of(cubitState.currentTermCourseCodes);
    _initialCredits = cubitState.currentTermCredits;
    _nameController = TextEditingController(text: cubitState.studentName);
    _idController = TextEditingController(text: cubitState.studentId);
    _advisorController = TextEditingController(
      text: cubitState.academicAdvisor,
    );
    _selectedYear = cubitState.academicYear;
    _selectedSemesterNumber = cubitState.currentSemesterNumber;
    _selectedMajor = cubitState.majorDepartment;
    _selectedMinor = cubitState.minorDepartment;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _advisorController.dispose();
    super.dispose();
  }

  int _getYearNumber(String yearText) {
    if (yearText.contains('1') || yearText.toLowerCase().contains('freshman')) {
      return 1;
    }
    if (yearText.contains('2') ||
        yearText.toLowerCase().contains('sophomore')) {
      return 2;
    }
    if (yearText.contains('3') || yearText.toLowerCase().contains('junior')) {
      return 3;
    }
    if (yearText.contains('4') || yearText.toLowerCase().contains('senior')) {
      return 4;
    }
    return 1;
  }

  void _savePersonalInfo() {
    context.read<AcademicProfileCubit>().updatePersonalInfo(
      name: _nameController.text.trim(),
      id: _idController.text.trim(),
      year: _selectedYear,
      advisor: _advisorController.text.trim(),
      major: _selectedMajor,
      minor: _selectedMinor,
      semesterNumber: _selectedSemesterNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(
          s.academicSetupTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: _finish,
            child: Text(
              s.finish,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryRoyalBlue,
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // 1. Step Indicator Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                _buildStepTab(0, s.step1PersonalTitle, Icons.badge_outlined),
                const SizedBox(width: 6),
                _buildStepTab(
                  1,
                  s.step2PassedCoursesTitle,
                  Icons.history_edu_outlined,
                ),
                const SizedBox(width: 6),
                _buildStepTab(
                  2,
                  s.step3CurrentSemesterTitle,
                  Icons.checklist_outlined,
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // 2. Step View Content
          Expanded(
            child: BlocBuilder<AcademicProfileCubit, AcademicProfileState>(
              builder: (context, state) {
                if (_currentStep == 0) {
                  return _buildStep1Personal(s, state);
                } else if (_currentStep == 1) {
                  return _buildStep2PassedCourses(s, isArabic, state);
                } else {
                  return _buildStep3CurrentSemester(s, isArabic, state);
                }
              },
            ),
          ),

          // 3. Bottom Step Navigation Buttons
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.borderSubtle)),
            ),
            child: Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _currentStep--);
                        },
                        child: Text(s.back),
                      ),
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentStep < 2) {
                          _savePersonalInfo();
                          setState(() => _currentStep++);
                        } else {
                          _finish();
                        }
                      },
                      child: Text(
                        _currentStep < 2 ? s.next : s.finish,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepTab(int index, String label, IconData icon) {
    final isActive = _currentStep == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          _savePersonalInfo();
          setState(() => _currentStep = index);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFEFF6FF) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive ? AppColors.primaryBlueLight : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive
                    ? AppColors.primaryRoyalBlue
                    : AppColors.textMuted,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                  color: isActive
                      ? AppColors.primaryRoyalBlue
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1Personal(AppStrings s, AcademicProfileState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryNavyDeep, AppColors.primaryRoyalBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppDimensions.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.rocket_launch_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.isArabic
                            ? 'بدء الإعداد الأكاديمي (Start Academic Setup)'
                            : 'Start Academic Setup',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        s.isArabic
                            ? 'سجل بياناتك ومقرراتك أولاً لتفعيل لوحة التحكم وأدوات الذكاء الاصطناعي'
                            : 'Register your academic record to unlock the complete platform & AI tools',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.primaryRoyalBlue,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.setupIntro,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.primaryRoyalBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Text(
            s.fullNameLabel,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.person_outline, size: 20),
            ),
          ),
          const SizedBox(height: 14),

          Text(
            s.studentIdLabel,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _idController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.badge_outlined, size: 20),
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'University & Faculty (الجامعة والكلية)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.universityFullName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.primaryRoyalBlue,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.facultyName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Major Department Selection
          const Text(
            'Academic Major (التخصص الرئيسي - 36 ساعة)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedMajor,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: 'MIS',
                    child: Text('MIS / BIS (قسم إدارة نظم المعلومات)'),
                  ),
                  DropdownMenuItem(
                    value: 'E-Commerce',
                    child: Text(
                      'E-Commerce & Systems (قسم التجارة الإلكترونية)',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Management',
                    child: Text('Business Management (قسم إدارة الأعمال)'),
                  ),
                  DropdownMenuItem(
                    value: 'Marketing',
                    child: Text('Marketing (قسم التسويق)'),
                  ),
                  DropdownMenuItem(
                    value: 'Accounting',
                    child: Text('Accounting (قسم المحاسبة)'),
                  ),
                  DropdownMenuItem(
                    value: 'Finance',
                    child: Text(
                      'Finance & Investment (قسم التمويل والاستثمار)',
                    ),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedMajor = val);
                },
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Minor Department Selection
          const Text(
            'Academic Minor (التخصص الفرعي - 15 ساعة)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedMinor,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: 'Management',
                    child: Text('Management Minor (تخصص فرعي إدارة أعمال)'),
                  ),
                  DropdownMenuItem(
                    value: 'MIS',
                    child: Text(
                      'MIS / BIS Minor (تخصص فرعي نظم معلومات إدارية)',
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'E-Commerce',
                    child: Text('E-Commerce Minor (تخصص فرعي تجارة إلكترونية)'),
                  ),
                  DropdownMenuItem(
                    value: 'Marketing',
                    child: Text('Marketing Minor (تخصص فرعي تسويق)'),
                  ),
                  DropdownMenuItem(
                    value: 'Accounting',
                    child: Text('Accounting Minor (تخصص فرعي محاسبة)'),
                  ),
                  DropdownMenuItem(
                    value: 'Finance',
                    child: Text('Finance Minor (تخصص فرعي تمويل واستثمار)'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedMinor = val);
                },
              ),
            ),
          ),
          const SizedBox(height: 14),

          Text(
            s.academicYearLabel,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedYear,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: 'Freshman (Year 1)',
                    child: Text('Freshman (Year 1) - الفرقة الأولى'),
                  ),
                  DropdownMenuItem(
                    value: 'Sophomore (Year 2)',
                    child: Text('Sophomore (Year 2) - الفرقة الثانية'),
                  ),
                  DropdownMenuItem(
                    value: 'Junior (Year 3)',
                    child: Text('Junior (Year 3) - الفرقة الثالثة'),
                  ),
                  DropdownMenuItem(
                    value: 'Senior (Year 4)',
                    child: Text('Senior (Year 4) - الفرقة الرابعة'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedYear = val);
                    context
                        .read<AcademicProfileCubit>()
                        .applyYearSemesterDefaults(
                          year: val,
                          semester: _selectedSemesterNumber,
                          major: _selectedMajor,
                        );
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 14),

          Text(
            s.currentSemesterLabel,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _selectedSemesterNumber,
                isExpanded: true,
                items: [
                  DropdownMenuItem(value: 1, child: Text(s.semester1Label)),
                  DropdownMenuItem(value: 2, child: Text(s.semester2Label)),
                  DropdownMenuItem(
                    value: 3,
                    child: Text(s.isArabic ? "الفصل الصيفي" : "Summer"),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedSemesterNumber = val);
                    context
                        .read<AcademicProfileCubit>()
                        .applyYearSemesterDefaults(
                          year: _selectedYear,
                          semester: val,
                          major: _selectedMajor,
                        );
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 14),

          Text(
            s.academicAdvisorLabel,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _advisorController,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.school_outlined, size: 20),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStep2PassedCourses(
    AppStrings s,
    bool isArabic,
    AcademicProfileState state,
  ) {
    final selectedYearNum = _getYearNumber(_selectedYear);
    final previousExpected = EeluCoursesCatalog.getPreviousExpectedCourses(
      currentYear: selectedYearNum,
      currentSemester: _selectedSemesterNumber,
      major: _selectedMajor,
      minor: _selectedMinor,
    );

    final failedCourses = state.getFailedOrUnpassedCourses();

    final filteredCourses = _showOnlyPreviousInStep2
        ? previousExpected
        : (_activeCategoryFilter == 'All'
              ? EeluCoursesCatalog.allCourses
              : _activeCategoryFilter == 'General'
              ? EeluCoursesCatalog.allCourses
                    .where((c) => c.category == 'General')
                    .toList()
              : _activeCategoryFilter == 'College'
              ? EeluCoursesCatalog.allCourses
                    .where((c) => c.category == 'College')
                    .toList()
              : EeluCoursesCatalog.allCourses
                    .where((c) => c.department == _activeCategoryFilter)
                    .toList());

    return Column(
      children: [
        // Live GPA & Credits Indicator Header
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            s.cumulativeGpa,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF166534),
                            ),
                          ),
                          Text(
                            '${state.cumulativeGpa} / 4.0',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            s.completedCredits,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.primaryRoyalBlue,
                            ),
                          ),
                          Text(
                            '${state.completedCredits} / ${state.graduationCreditHours}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryRoyalBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (failedCourses.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: AppColors.destructiveRed,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'تنبيه: لديك ${failedCourses.length} مقررات سابقة غير مجتازة (راسب) ستظهر في خطوة 3 لتسجيل إعادتها.'
                              : 'Notice: You have ${failedCourses.length} unpassed/failed courses that will appear in Step 3 for retake registration.',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.destructiveRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Quick Setup Actions Toolbar
        Container(
          color: const Color(0xFFF8FAFC),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Toggle button: Previous Courses vs All
                ActionChip(
                  avatar: Icon(
                    _showOnlyPreviousInStep2 ? Icons.filter_alt : Icons.list,
                    size: 14,
                    color: _showOnlyPreviousInStep2
                        ? Colors.white
                        : AppColors.primaryRoyalBlue,
                  ),
                  label: Text(
                    _showOnlyPreviousInStep2
                        ? (isArabic
                              ? 'مواد سنواتي السابقة (${previousExpected.length})'
                              : 'My Previous Courses (${previousExpected.length})')
                        : (isArabic
                              ? 'كل مقررات الكلية (${EeluCoursesCatalog.allCourses.length})'
                              : 'All Catalog (${EeluCoursesCatalog.allCourses.length})'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _showOnlyPreviousInStep2
                          ? Colors.white
                          : AppColors.primaryRoyalBlue,
                    ),
                  ),
                  backgroundColor: _showOnlyPreviousInStep2
                      ? AppColors.primaryRoyalBlue
                      : Colors.white,
                  onPressed: () {
                    setState(
                      () =>
                          _showOnlyPreviousInStep2 = !_showOnlyPreviousInStep2,
                    );
                  },
                ),
                const SizedBox(width: 8),
                if (previousExpected.isNotEmpty) ...[
                  ActionChip(
                    avatar: const Icon(
                      Icons.done_all,
                      size: 14,
                      color: Color(0xFF166534),
                    ),
                    label: Text(
                      isArabic ? 'اجتياز الكل (B+)' : 'Pass All (B+)',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF166534),
                      ),
                    ),
                    backgroundColor: const Color(0xFFDCFCE7),
                    onPressed: () {
                      context
                          .read<AcademicProfileCubit>()
                          .markAllPreviousAsPassed(
                            previousExpected,
                            defaultGrade: 'B+',
                          );
                    },
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(
                      Icons.star,
                      size: 14,
                      color: AppColors.accentTeal,
                    ),
                    label: Text(
                      isArabic ? 'اجتياز الكل (A)' : 'Pass All (A)',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accentTeal,
                      ),
                    ),
                    backgroundColor: const Color(0xFFCCFBF1),
                    onPressed: () {
                      context
                          .read<AcademicProfileCubit>()
                          .markAllPreviousAsPassed(
                            previousExpected,
                            defaultGrade: 'A',
                          );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),

        if (!_showOnlyPreviousInStep2) ...[
          // Category & Department Filter Chips if showing all
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                _buildCategoryChip('All', isArabic ? 'الكل' : 'All'),
                _buildCategoryChip(
                  'General',
                  isArabic ? 'متطلبات عامة (25)' : 'General (25 Cr)',
                ),
                _buildCategoryChip(
                  'College',
                  isArabic ? 'متطلبات الكلية (56+6)' : 'Faculty Core (62 Cr)',
                ),
                _buildCategoryChip(
                  'MIS',
                  isArabic ? 'إدارة نظم المعلومات (36)' : 'MIS / BIS (36 Cr)',
                ),
                _buildCategoryChip(
                  'E-Commerce',
                  isArabic ? 'التجارة الإلكترونية (36)' : 'E-Commerce (36 Cr)',
                ),
                _buildCategoryChip(
                  'Management',
                  isArabic ? 'إدارة الأعمال (36)' : 'Management (36 Cr)',
                ),
                _buildCategoryChip(
                  'Marketing',
                  isArabic ? 'التسويق (36)' : 'Marketing (36 Cr)',
                ),
                _buildCategoryChip(
                  'Accounting',
                  isArabic ? 'المحاسبة (36)' : 'Accounting (36 Cr)',
                ),
                _buildCategoryChip(
                  'Finance',
                  isArabic ? 'التمويل والاستثمار (36)' : 'Finance (36 Cr)',
                ),
              ],
            ),
          ),
        ],
        const Divider(height: 1),

        // If Freshman Year 1 Sem 1, show message
        if (_showOnlyPreviousInStep2 && previousExpected.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.celebration_outlined,
                      size: 48,
                      color: AppColors.accentTeal,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isArabic
                          ? 'أهلاً بك! أنت طالب مستجد بالفرقة الأولى'
                          : 'Welcome! You are a new Freshman student',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isArabic
                          ? 'لا توجد مقررات سابقة بعد للترم الأول. اضغط على زر "التالي" بالأسفل لتسجيل موادك للفصل الدراسي الأول مباشرة.'
                          : 'No previous semester courses yet. Click "Next" below to register your current semester courses.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          // List of selectable courses
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: filteredCourses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final course = filteredCourses[index];
                final isEnrolledInPassedMap = state.passedCoursesWithGrades
                    .containsKey(course.code);
                final grade = state.passedCoursesWithGrades[course.code] ?? 'A';
                final isFailed = isEnrolledInPassedMap && grade == 'F';
                final isPassed = isEnrolledInPassedMap && grade != 'F';

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isFailed
                        ? const Color(0xFFFEF2F2)
                        : isPassed
                        ? const Color(0xFFF8FAFC)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isFailed
                          ? const Color(0xFFFCA5A5)
                          : isPassed
                          ? AppColors.accentTeal
                          : AppColors.borderSubtle,
                      width: (isPassed || isFailed) ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: isEnrolledInPassedMap && !isFailed,
                        activeColor: AppColors.accentTeal,
                        onChanged: (val) {
                          final cubit = context.read<AcademicProfileCubit>();
                          final isCurrentlyPassed = cubit.state.passedCoursesWithGrades.containsKey(course.code);
                          if (val == true && !isCurrentlyPassed) {
                            cubit.togglePassedCourse(course.code, 'B+');
                          } else if (val == false && isCurrentlyPassed) {
                            cubit.togglePassedCourse(course.code, 'B+');
                          }
                        },
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  course.code,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: isFailed
                                        ? AppColors.destructiveRed
                                        : AppColors.primaryBlueLight,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isFailed
                                        ? const Color(0xFFFEE2E2)
                                        : const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${course.credits} Cr',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: isFailed
                                          ? AppColors.destructiveRed
                                          : AppColors.primaryRoyalBlue,
                                    ),
                                  ),
                                ),
                                if (isFailed) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.destructiveRed,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      isArabic
                                          ? 'راسب / للإعادة'
                                          : 'Failed / Retake',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              course.localizedName(isArabic),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isFailed
                                    ? AppColors.destructiveRed
                                    : AppColors.textMain,
                              ),
                            ),
                            if (course.prerequisites.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Pre-req: ${course.prerequisites.join(', ')}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFFD97706),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Grade Selector Dropdown
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isFailed
                                ? AppColors.destructiveRed
                                : AppColors.borderSubtle,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: isEnrolledInPassedMap ? grade : 'F',
                            items: _gradeOptions
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(
                                      g == 'F' ? '$g (راسب)' : g,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: g == 'F'
                                            ? AppColors.destructiveRed
                                            : AppColors.textMain,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (newGrade) {
                              if (newGrade != null) {
                                context
                                    .read<AcademicProfileCubit>()
                                    .updateCourseGrade(course.code, newGrade);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildStep3CurrentSemester(
    AppStrings s,
    bool isArabic,
    AcademicProfileState state,
  ) {
    final currentCredits = state.currentTermCredits;
    final isNormal = state.isCreditLoadNormal;
    final isOver = state.isOverloaded;

    final selectedYearNum = _getYearNumber(_selectedYear);
    final selectedSemNum = _selectedSemesterNumber;

    final eligible = state.eligibleTermCourses;
    final designatedCodes = state.designatedTermCourses
        .map((c) => c.code)
        .toSet();
    final relevantCourses = eligible
        .where((c) => designatedCodes.contains(c.code))
        .toList();
    final backlogCourses = eligible
        .where((c) => !designatedCodes.contains(c.code))
        .toList();

    final unlocked = state.newlySatisfiedPrerequisites(
      state.currentTermCourseCodes,
    );
    final lost = state
        .newlySatisfiedPrerequisites(_initialSelection)
        .difference(unlocked)
        .difference(state.currentTermCourseCodes);
    final delta = currentCredits - _initialCredits;
    final deltaText = delta == 0 ? '' : ' (${delta > 0 ? '+' : ''}$delta)';
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.screenMarginHorizontal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!state.canSelfRegister) ...[
            _buildRegistrationViewOnlyBanner(isArabic, state),
            const SizedBox(height: 14),
          ],
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_tree_outlined),
              title: Text(
                isArabic
                    ? 'معاينة الاختيار • $currentCredits ساعة$deltaText'
                    : 'Selection preview • $currentCredits credits$deltaText',
              ),
              subtitle: Text(
                [
                  isArabic
                      ? 'مواد تكتمل متطلباتها عند اجتياز اختيارك: ${unlocked.isEmpty ? "—" : unlocked.join(", ")}'
                      : 'Prerequisites met if you pass this selection: ${unlocked.isEmpty ? "—" : unlocked.join(", ")}',
                  if (lost.isNotEmpty)
                    isArabic
                        ? 'مواد ستظل بعض متطلباتها ناقصة بعد الحذف: ${lost.join(", ")}'
                        : 'Prerequisites no longer covered: ${lost.join(", ")}',
                ].join('\n'),
              ),
            ),
          ),
          if (widget.reviewCourse != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  [
                    isArabic ? 'راجع المادة' : 'Review course',
                    widget.reviewCourse!,
                    if (widget.replacement != null)
                      (isArabic ? 'البديل المقترح' : 'Suggested replacement'),
                    if (widget.replacement != null) widget.replacement!,
                  ].join(' • '),
                ),
              ),
            ),
          // Registration Rule Card (Extracted from EELU Bylaws image 3)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isNormal
                  ? const Color(0xFFF0FDF4)
                  : isOver
                  ? const Color(0xFFFEF2F2)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isNormal
                    ? const Color(0xFFBBF7D0)
                    : isOver
                    ? const Color(0xFFFCA5A5)
                    : const Color(0xFFFDE68A),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            isNormal
                                ? Icons.check_circle_outline
                                : Icons.warning_amber_rounded,
                            color: isNormal
                                ? AppColors.emeraldGreen
                                : isOver
                                ? AppColors.destructiveRed
                                : AppColors.warningAmber,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isNormal
                                  ? (state.isSummer
                                        ? (isArabic
                                              ? 'ضمن الحد الصيفي (٩ ساعات)'
                                              : 'Within summer limit (9 credits)')
                                        : s.normalLoadStatus)
                                  : isOver
                                  ? s.overloadWarning
                                  : s.underLoadWarning,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: isNormal
                                    ? const Color(0xFF166534)
                                    : isOver
                                    ? AppColors.destructiveRed
                                    : const Color(0xFFB45309),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$currentCredits Cr',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.creditLoadRuleSummary,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Interactive Semester & Year Filter Box
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
              boxShadow: AppDimensions.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'تصفية المواد المتاحة:'
                            : 'Filter Available Courses:',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: AppColors.textMain,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
                const SizedBox(height: 8),

                // Year selector pills
                Row(
                  children: [
                    Expanded(
                      child: _buildSemesterPill(
                        label: isArabic ? 'الفرقة ١' : 'Year 1',
                        isSelected: selectedYearNum == 1,
                        onTap: () {
                          setState(() => _selectedYear = 'Freshman (Year 1)');
                          _savePersonalInfo();
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildSemesterPill(
                        label: isArabic ? 'الفرقة ٢' : 'Year 2',
                        isSelected: selectedYearNum == 2,
                        onTap: () {
                          setState(() => _selectedYear = 'Sophomore (Year 2)');
                          _savePersonalInfo();
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildSemesterPill(
                        label: isArabic ? 'الفرقة ٣' : 'Year 3',
                        isSelected: selectedYearNum == 3,
                        onTap: () {
                          setState(() => _selectedYear = 'Junior (Year 3)');
                          _savePersonalInfo();
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildSemesterPill(
                        label: isArabic ? 'الفرقة ٤' : 'Year 4',
                        isSelected: selectedYearNum == 4,
                        onTap: () {
                          setState(() => _selectedYear = 'Senior (Year 4)');
                          _savePersonalInfo();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'طلب استثناء فصل التخرج'
                            : 'Request graduation-term exception',
                      ),
                    ),
                    Switch(
                      value: state.isGraduating,
                      onChanged: state.canSelfRegister
                          ? context
                                .read<AcademicProfileCubit>()
                                .setGraduatingStatus
                          : null,
                    ),
                  ],
                ),
                // Semester selector pills
                Row(
                  children: [
                    Expanded(
                      child: _buildSemesterPill(
                        label: s.semester1Label,
                        isSelected: selectedSemNum == 1,
                        onTap: () {
                          setState(() => _selectedSemesterNumber = 1);
                          _savePersonalInfo();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSemesterPill(
                        label: s.semester2Label,
                        isSelected: selectedSemNum == 2,
                        onTap: () {
                          setState(() => _selectedSemesterNumber = 2);
                          _savePersonalInfo();
                        },
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _selectedSemesterNumber = 3);
                    _savePersonalInfo();
                  },
                  child: Text(isArabic ? 'الفصل الصيفي' : 'Summer'),
                ),
                if (selectedYearNum >= 3) ...[
                  const SizedBox(height: 10),
                  Text(
                    isArabic
                        ? 'تخصص الفرقة الدراسية:'
                        : 'Specialization Major:',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildMajorPill('MIS', 'MIS / BIS', isArabic),
                        const SizedBox(width: 6),
                        _buildMajorPill(
                          'E-Commerce',
                          isArabic ? 'تجارة إلكترونية' : 'E-Commerce',
                          isArabic,
                        ),
                        const SizedBox(width: 6),
                        _buildMajorPill(
                          'Management',
                          isArabic ? 'إدارة أعمال' : 'Management',
                          isArabic,
                        ),
                        const SizedBox(width: 6),
                        _buildMajorPill(
                          'Marketing',
                          isArabic ? 'تسويق' : 'Marketing',
                          isArabic,
                        ),
                        const SizedBox(width: 6),
                        _buildMajorPill(
                          'Accounting',
                          isArabic ? 'محاسبة' : 'Accounting',
                          isArabic,
                        ),
                        const SizedBox(width: 6),
                        _buildMajorPill(
                          'Finance',
                          isArabic ? 'تمويل واستثمار' : 'Finance',
                          isArabic,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // Target badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.school,
                        size: 16,
                        color: AppColors.primaryRoyalBlue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'الفرقة $selectedYearNum • الترم $selectedSemNum • تخصص: $_selectedMajor (${relevantCourses.length} مقررات دراسية محددة)'
                              : 'Year $selectedYearNum • Sem $selectedSemNum • Major: $_selectedMajor (${relevantCourses.length} designated courses)',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryRoyalBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 1. Backlog / Retake Courses Section (from previous terms)
          if (backlogCourses.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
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
                        Icons.warning_amber_rounded,
                        color: Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isArabic
                              ? 'مواد سابقة متبقية للإعادة (${backlogCourses.length} مقررات غير مجتازة)'
                              : 'Backlog / Retake Courses (${backlogCourses.length} unpassed)',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isArabic
                        ? 'حدد المواد التي ترغب في إعادة تسجيلها ودراستها هذا الفصل مع موادك الحالية:'
                        : 'Select courses you want to retake this term along with your current schedule:',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...backlogCourses.map((course) {
                    final isEnrolled = state.currentTermCourseCodes.contains(
                      course.code,
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: isEnrolled
                            ? const Color(0xFFFFFBEB)
                            : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isEnrolled
                                ? const Color(0xFFD97706)
                                : AppColors.borderSubtle,
                            width: isEnrolled ? 1.5 : 1,
                          ),
                        ),
                        child: CheckboxListTile(
                          value: isEnrolled,
                          activeColor: const Color(0xFFD97706),
                          title: Text(
                            course.localizedName(isArabic),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                          subtitle: Text(
                            '${course.code} • ${course.credits} Cr • ${isArabic ? 'مقرر إعادة' : 'Retake'}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFFD97706),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onChanged: state.canSelfRegister
                              ? (_) {
                                  context
                                      .read<AcademicProfileCubit>()
                                      .toggleCurrentTermCourse(course.code);
                                }
                              : null,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Header with Select All / Deselect All
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isArabic
                      ? 'مواد الفصل الدراسي الحالي المقررة (${relevantCourses.length})'
                      : 'Designated Current Term Courses (${relevantCourses.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (relevantCourses.isNotEmpty && state.canSelfRegister)
                InkWell(
                  onTap: !state.canSelfRegister
                      ? null
                      : () {
                    final allSelected = relevantCourses.every(
                      (c) => state.currentTermCourseCodes.contains(c.code),
                    );
                    if (allSelected) {
                      context
                          .read<AcademicProfileCubit>()
                          .setAllCurrentTermCourses(
                            state.currentTermCourseCodes.difference(
                              relevantCourses.map((c) => c.code).toSet(),
                            ),
                          );
                    } else {
                      context
                          .read<AcademicProfileCubit>()
                          .setAllCurrentTermCourses({
                            ...state.currentTermCourseCodes,
                            ...relevantCourses.map((c) => c.code),
                          });
                    }
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          relevantCourses.every(
                                (c) => state.currentTermCourseCodes.contains(
                                  c.code,
                                ),
                              )
                              ? Icons.check_box_outlined
                              : Icons.playlist_add_check,
                          size: 16,
                          color: AppColors.primaryRoyalBlue,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          relevantCourses.every(
                                (c) => state.currentTermCourseCodes.contains(
                                  c.code,
                                ),
                              )
                              ? (isArabic ? 'إلغاء تحديد الكل' : 'Deselect All')
                              : (isArabic
                                    ? 'تحديد مواد الترم'
                                    : 'Select Term Courses'),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryRoyalBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Course checklist for current term
          relevantCourses.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_outlined,
                          size: 36,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isArabic
                              ? 'لا توجد مقررات محددة لهذا السيمستر والتخصص حالياً.'
                              : (state.isSummer
                                    ? 'Summer courses require a published university schedule.'
                                    : 'No eligible courses. Review your passed courses and prerequisites.'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: relevantCourses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final course = relevantCourses[index];
                    final isEnrolled = state.currentTermCourseCodes.contains(
                      course.code,
                    );
                    final failedCodes = backlogCourses
                        .map((c) => c.code)
                        .toSet();
                    final hasFailedPrereq = course.prerequisites.any(
                      (req) => failedCodes.contains(req),
                    );

                    return Material(
                      color: isEnrolled
                          ? const Color(0xFFEFF6FF)
                          : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isEnrolled
                              ? AppColors.primaryRoyalBlue
                              : AppColors.borderSubtle,
                          width: isEnrolled ? 1.5 : 1,
                        ),
                      ),
                      child: CheckboxListTile(
                        value: isEnrolled,
                        activeColor: AppColors.primaryRoyalBlue,
                        title: Text(
                          course.localizedName(isArabic),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${course.code} • ${course.credits} ${s.creditHours} (${course.department})',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (hasFailedPrereq) ...[
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isArabic
                                      ? '⚠️ تحذير: لم تجتز المتطلب السابق (${course.prerequisites.join(', ')})'
                                      : '⚠️ Warning: Unmet prerequisite (${course.prerequisites.join(', ')})',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        onChanged: state.canSelfRegister
                            ? (_) {
                                context
                                    .read<AcademicProfileCubit>()
                                    .toggleCurrentTermCourse(course.code);
                              }
                            : null,
                      ),
                    );
                  },
                ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildRegistrationViewOnlyBanner(
    bool isArabic,
    AcademicProfileState state,
  ) {
    final message = switch (state.registrationStatus) {
      RegistrationStatus.adminRegistered =>
        isArabic
            ? 'تم تسجيل مقرراتك بواسطة الإدارة، والتسجيل مقفل للعرض فقط. أي تعديل يتم بتجاوز موثق من الإدارة.'
            : 'Your courses were registered by Admin and are locked (view-only). Changes need a documented Admin override.',
      RegistrationStatus.approved =>
        isArabic
            ? 'تم اعتماد تسجيلك وهو مقفل للعرض فقط. أي تعديل يتم بتجاوز موثق من الإدارة.'
            : 'Your registration is approved and locked (view-only). Changes need a documented Admin override.',
      RegistrationStatus.pendingAdviser =>
        isArabic
            ? 'تسجيلك بانتظار اعتماد المرشد الأكاديمي وهو مقفل للعرض فقط حتى صدور القرار.'
            : 'Your registration is pending Adviser approval and is view-only until a decision is made.',
      _ =>
        isArabic
            ? 'تسجيل مقررات الفرقة الأولى يتم بواسطة الإدارة. أكمل ملفك هنا دون اختيار مقررات، وستظهر مقرراتك بعد تسجيل الإدارة لها.'
            : 'First-year course registration is done by Admin. Complete your profile here without selecting courses; they will appear once Admin registers them.',
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: Color(0xFFD97706),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSemesterPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryRoyalBlue
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primaryRoyalBlue : Colors.transparent,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.textMain,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMajorPill(String majorCode, String label, bool isArabic) {
    final isSelected = _selectedMajor == majorCode;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedMajor = majorCode);
        _savePersonalInfo();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentTeal : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.accentTeal : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textMain,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String categoryKey, String label) {
    final isSelected = _activeCategoryFilter == categoryKey;
    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        selected: isSelected,
        selectedColor: AppColors.primaryRoyalBlue,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppColors.textMain,
        ),
        onSelected: (_) {
          setState(() => _activeCategoryFilter = categoryKey);
        },
      ),
    );
  }
}
