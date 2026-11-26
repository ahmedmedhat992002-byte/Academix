import 'package:flutter/material.dart';

/// Comprehensive localization support for English and Egyptian/Standard Arabic.
class AppStrings {
  final Locale locale;
  AppStrings(this.locale);

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings) ??
        AppStrings(const Locale('en'));
  }

  bool get isArabic => locale.languageCode == 'ar';

  // Common
  String get appTitle => isArabic ? 'نظام تحليل الأداء الأكاديمي والتوصيات' : 'Acadmix AI';
  String get appSubtitle => isArabic
      ? 'نظام تحليل الأداء الأكاديمي والتوصيات الذكية'
      : 'Academic Performance Analysis & Recommendation';
  String get info => isArabic ? 'تفاصيل' : 'Info';
  String get cancel => isArabic ? 'إلغاء' : 'Cancel';
  String get apply => isArabic ? 'تطبيق' : 'Apply';
  String get close => isArabic ? 'إغلاق' : 'Close';
  String get next => isArabic ? 'التالي' : 'Next';
  String get back => isArabic ? 'السابق' : 'Back';
  String get saveAndContinue => isArabic ? 'حفظ ومتابعة' : 'Save & Continue';
  String get finish => isArabic ? 'إتمام وحفظ السجل الأكاديمي' : 'Complete & Save Profile';

  // Navigation Tabs
  String get tabAnalytics => isArabic ? 'التحليلات' : 'Analytics';
  String get tabHub => isArabic ? 'التوصيات' : 'Hub';
  String get tabAbout => isArabic ? 'عن المشروع' : 'About';
  String get tabProfile => isArabic ? 'الملف الشخصي' : 'Profile';

  // Screen 1: Auth
  String get welcomeBack => isArabic ? 'مرحباً بعودتك' : 'Welcome Back';
  String get student => isArabic ? 'طالب' : 'Student';
  String get advisor => isArabic ? 'مرشد أكاديمي' : 'Advisor';
  String get admin => isArabic ? 'مسؤول النظام' : 'Admin';
  String get universityEmail => isArabic ? 'البريد الجامعي' : 'University Email';
  String get emailHint => 'name@example.com';
  String get emailInstruction => '';
  String get password => isArabic ? 'كلمة المرور' : 'Password';
  String get forgotPassword => isArabic ? 'نسيت كلمة المرور؟' : 'Forgot Password?';
  String get keepMeSignedIn => isArabic ? 'تذكر تسجيل دخولي' : 'Keep me signed in';
  String get biometricEnabled => isArabic ? 'البصمة مفعلة' : 'Biometric enabled';
  String get signIn => isArabic ? 'تسجيل الدخول' : 'Sign In';
  String get facultyName => isArabic ? 'كلية الدراسات التجارية وإدارة الأعمال' : 'Faculty of Business Studies & Administration';
  String get encryptedSession => isArabic ? 'جلسة أكاديمية مشفرة بتقنية AES-256' : 'AES-256 Encrypted Academic Session';
  String get firstTimeStudentSetup => isArabic
      ? 'طالب جديد لأول مرة؟ اضغط هنا لإدخال سجلك الأكاديمي واختيار المواد'
      : 'First-time student? Setup your academic record & courses';

  // Screen 2: Dashboard / Analytics
  String get welcomeBackStudent => isArabic ? 'أهلاً بك 👋' : 'Welcome back 👋';
  String get studentName => isArabic ? 'حسام الدين' : 'Hossam Eldien';
  String get studentDegree => isArabic ? 'بكالوريوس نظم معلومات • الفرقة الرابعة' : 'B.Sc. BIS • Senior';
  String get academicKeyMetrics => isArabic ? 'المؤشرات الأكاديمية الرئيسية' : 'Academic Key Metrics';
  String get termSpring2026 => isArabic ? 'فصل ربيع 2026' : 'Spring 2026 Term';
  String get cumulativeGpa => isArabic ? 'المعدل التراكمي' : 'Cumulative GPA';
  String get deansHonorList => isArabic ? 'قائمة عميد الشرف الأكاديمي' : "Dean's Honor List";
  String get completedCredits => isArabic ? 'الساعات المعتمدة' : 'Completed Credits';
  String get creditsToGraduate => isArabic ? '36 ساعة متبقية للتخرج' : '36 credits to graduate';
  String get attendanceRate => isArabic ? 'نسبة الحضور' : 'Attendance Rate';
  String get excellentStanding => isArabic ? 'حالة ممتازة (حضور منتظم)' : 'Excellent Standing (Good Standing)';
  String get lecturesCount => isArabic ? 'حضر 138 من 150 محاضرة هذا الفصل' : 'Attended 138 of 150 lectures this semester';
  String get gpaProgressTitle => isArabic ? 'تطور المعدل فصلياً' : 'Semester-by-Semester GPA Progress';
  String get targetGpa => isArabic ? 'المستهدف 3.50' : 'Target 3.50';
  String get gpaTrajectorySubtitle => isArabic ? 'المسار التاريخي من السنة الأولى حتى التخرج' : 'Historical trajectory from Freshman to Senior';
  String get subjectCompetency => isArabic ? 'إتقان الكفاءات الدراسية' : 'Subject Competency Mastery';
  String get aiEvaluated => isArabic ? 'تقييم الذكاء الاصطناعي' : 'AI Evaluated';
  String get humanResource => isArabic ? 'إدارة الموارد البشرية' : 'Human Resource';
  String get graduationProject => isArabic ? 'مشروع التخرج' : 'Graduation Project';
  String get productionOperation => isArabic ? 'إدارة الإنتاج والعمليات' : 'Production and operation';
  String get smartAiInsightHeader => isArabic ? 'رؤية ذكية للمسار الأكاديمي' : 'SMART AI CURRICULAR INSIGHT';
  String get smartAiInsightBody => isArabic
      ? 'فرصة تعزيز: زيادة 4% في مادة الرياضيات القادمة تؤهلك لمرتبة الشرف العليا (Magna Cum Laude).'
      : 'Boost Opportunity: +4% in upcoming Math elevates your standing to Magna Cum Laude.';
  String get exploreStudyPlan => isArabic ? 'استكشف الخطة الدراسية' : 'Explore Study Plan';

  // Screen 3: Recommendations Hub
  String get aiCurricularEngine => isArabic ? 'محرك المناهج الذكي' : 'AI CURRICULAR ENGINE';
  String get recommendationsHub => isArabic ? 'مركز التوصيات الأكاديمية' : 'Recommendations Hub';
  String get recommendationsSubtitle => isArabic
      ? 'مقررات ومسارات مهنية مخصصة وفقاً لسجلك الأكاديمي.'
      : 'Personalized courses & career roadmaps tailored to your transcript.';
  String get searchElectivesHint => isArabic ? 'ابحث في المواد الاختيارية، المسارات، المهارات...' : 'Search electives, careers, skills...';
  String get electiveCoursesTab => isArabic ? 'مقررات اختيارية (4)' : 'Elective Courses (4)';
  String get careerTracksTab => isArabic ? 'مسارات وظيفية' : 'Career Tracks';
  String get resourcesTab => isArabic ? 'مصادر دراسية' : 'Resources';
  String get addToSemesterPlan => isArabic ? '+ إضافة إلى خطة الفصل' : '+ Add to Semester Plan';
  String get addedToPlan => isArabic ? '✓ مضاف للخطة' : '✓ Added to Plan';
  String get strategicEnrollRecommended => isArabic ? '✓ تسجيل استراتيجي موصى به' : '✓ Strategic Enroll Recommended';
  String get match => isArabic ? 'توافق' : 'Match';
  String get intermediate => isArabic ? 'متوسط' : 'Intermediate';
  String get advanced => isArabic ? 'متقدم' : 'Advanced';
  String get project => isArabic ? 'مشروع' : 'Project';
  String get bisDepartment => isArabic ? 'نظم معلومات الأعمال' : 'Business Information System';
  String get gpaBooster => isArabic ? 'رافع للمعدل' : 'GPA Booster';
  String get mathAlertSolution => isArabic ? '⚠️ يعالج إنذار الرياضيات • الدرجة المتوقعة: A / A-' : '⚠️ Solves Math Alert • Expected Grade: A / A-';

  // Screen 4: About
  String get gradProjectYear => isArabic ? 'مشروع تخرج 2026' : 'GRADUATION PROJECT 2026';
  String get projectFullName => isArabic
      ? 'نظام تحليل الأداء الأكاديمي والتوصيات الأكاديمية الذكية'
      : 'Academic Performance Analysis & Recommendation System';
  String get bisDeptName => isArabic ? 'قسم نظم معلومات الأعمال' : 'Dept. of Business Information System';
  String get academicSupervision => isArabic ? 'الإشراف الأكاديمي' : 'Academic Supervision';
  String get projectAdvisorMentor => isArabic ? 'المشرف والمستشار الأكاديمي' : 'PROJECT ADVISOR & MENTOR';
  String get supervisorName => isArabic ? 'أ.د. جنة' : 'Prof. Dr. Ganna';
  String get supervisorTitle => isArabic ? 'أستاذ نظم معلومات الأعمال' : 'Professor of BIS';
  String get projectDevTeam => isArabic ? 'فريق تطوير المشروع' : 'Project Development Team';
  String get member1Name => isArabic ? 'حسام' : 'Hossam';
  String get member1Role => isArabic ? 'مهندس واجهات ومطور فلاتر رئيسي' : 'Lead Flutter & Mobile Architect';
  String get member1Desc => isArabic ? 'واجهات Material 3، إدارة الحالة بـ Bloc ورسوم بيانية' : 'Material 3 UI, Bloc & Analytics Visualization';
  String get member2Name => isArabic ? 'مصطفى' : 'Mostafa';
  String get member2Role => isArabic ? 'مهندس ذكاء اصطناعي وتحليل بيانات' : 'AI & Data Intelligence Engineer';
  String get member2Desc => isArabic ? 'نماذج تنبؤ الدرجات والرسوم البيانية المعرفية' : 'Predictive Grade Models & Curricular Graphs';
  String get member3Name => isArabic ? 'لمار' : 'Lamar';
  String get member3Role => isArabic ? 'مهندس البنية التحتية والسحابة' : 'Network & Cloud Infrastructure';
  String get member3Desc => isArabic ? 'تسجيل دخول موحد SSO/SAML وأمن واجهات السحابة' : 'Institutional SSO/SAML, Cloud APIs & Security';
  String get viewRepoGithub => isArabic ? 'استعراض مستودع المشروع على GitHub' : 'View Project Repository on GitHub';
  String get contactGradCommittee => isArabic ? 'التواصل مع لجنة مشاريع التخرج' : 'Contact Graduation Committee';
  String get eeluStructureTitle => isArabic ? 'الهيكل التنظيمي للجامعة والكلية' : 'EELU University & Faculty Structure';
  String get eeluRegistrationRulesTitle => isArabic ? 'شروط وقواعد التسجيل والعبء الدراسي' : 'Registration Rules & Academic Credit Load';
  String get viewBylawsGuide => isArabic ? 'عرض اللائحة ونظام الساعات المعتمدة' : 'View Faculty Bylaws & Credit Hours';

  // Screen 5: Profile & Sign Out
  String get profileTitle => isArabic ? 'الملف الأكاديمي' : 'Academic Profile';
  String get activeMatriculatedStudent => isArabic ? 'طالب مسجل نشط' : 'Active Matriculated Student';
  String get universityFullName => isArabic ? 'الجامعة المصرية للتعلم الإلكتروني' : 'Egyptian E-Learning University';
  String get studentFullName => isArabic ? 'حسام الدين خالد' : 'Hossam Eldien Khaled';
  String get studentIdNumber => isArabic ? '2202399' : '2202399';
  String get academicYearSenior => isArabic ? 'الفرقة الرابعة (سينيور)' : 'Senior (Year 4)';
  String get academicAccount => isArabic ? 'الحساب الأكاديمي' : 'ACADEMIC ACCOUNT';
  String get notificationPreferences => isArabic ? 'تفضيلات الإشعارات والتنبيهات' : 'Notification Preferences';
  String get editAcademicProfile => isArabic ? 'تحديث السجل الأكاديمي والمقررات' : 'Update Academic Profile & Courses';
  String get languageSettings => isArabic ? 'اللغة / Language' : 'Language / اللغة';
  String get switchLanguage => isArabic ? 'English' : 'العربية';
  String get signOut => isArabic ? 'تسجيل الخروج' : 'Sign Out';
  String get signOutDialogTitle => isArabic ? 'هل أنت متأكد من تسجيل الخروج؟' : 'Are you sure you want to sign out?';
  String get signOutDialogSubtitle => isArabic
      ? 'تسجيل الخروج سينهي جلستك النشطة على هذا الجهاز. الخطط المحفوظة ورؤى الذكاء الاصطناعي محفوظة بأمان.'
      : 'Signing out will end your authenticated session on this device. Offline plans and AI Insights are safely saved.';
  String get activeUserLabel => isArabic ? 'المستخدم النشط' : 'Active User';
  String get cloudSyncStatus => isArabic ? 'المزامنة السحابية' : 'Cloud Sync';
  String get syncedMinutesAgo => isArabic ? 'تمت المزامنة منذ دقيقتين' : 'Synced 2 minutes ago';

  // Academic Setup & Onboarding Strings
  String get academicSetupTitle => isArabic ? 'إعداد السجل الأكاديمي للطالب' : 'Student Academic Profile Setup';
  String get setupIntro => isArabic
      ? 'قم بإدخال بياناتك الأكاديمية والمقررات المسجلة لحساب المعدل التراكمي ومطابقة شروط اللائحة بدقة.'
      : 'Enter your academic information and courses to calculate your GPA and match faculty rules.';
  String get step1PersonalTitle => isArabic ? '1. البيانات الأكاديمية' : '1. Academic Info';
  String get step2PassedCoursesTitle => isArabic ? '2. المقررات السابقة والمعدل' : '2. Passed Courses';
  String get step3CurrentSemesterTitle => isArabic ? '3. تسجيل الفصل الحالي' : '3. Current Semester';
  String get fullNameLabel => isArabic ? 'الاسم بالكامل' : 'Full Name';
  String get studentIdLabel => isArabic ? 'الرقم الجامعي / كود الطالب' : 'Student ID';
  String get academicYearLabel => isArabic ? 'السنة الدراسية / المستوى' : 'Academic Year / Level';
  String get currentSemesterLabel => isArabic ? 'الفصل الدراسي الحالي' : 'Current Semester';
  String get semester1Label => isArabic ? 'الترم الأول (Semester 1)' : 'Semester 1 (Fall)';
  String get semester2Label => isArabic ? 'الترم الثاني (Semester 2)' : 'Semester 2 (Spring)';
  String get filterStrictlyLabel => isArabic ? 'تصفية بمقررات السيمستر والتخصص فقط' : 'Filter by Semester & Major only';
  String get filterAllCoursesLabel => isArabic ? 'عرض كل مقررات اللائحة' : 'Show All Courses in Catalog';
  String get academicAdvisorLabel => isArabic ? 'المرشد الأكاديمي المخصص' : 'Assigned Academic Advisor';
  String get creditLoadRuleSummary => isArabic
      ? 'العبء الدراسي الاعتيادي: (6 - 19) ساعة معتمدة للفصل الدراسي الواحد. (الصيفي: حد أقصى 9 ساعات أو 11 للتخرج).'
      : 'Standard credit load: 6 - 19 credit hours per semester (Summer: max 9 or 11 for graduation).';
  String get selectCoursesPassed => isArabic
      ? 'اختر المقررات التي اجتزتها وحدد تقديرك لحساب المعدل التراكمي تلقائياً:'
      : 'Select completed courses and set your grade to automatically calculate your Cumulative GPA:';
  String get selectCurrentSemesterCourses => isArabic
      ? 'اختر مقررات الفصل الحالي مع مراعاة العبء الدراسي الاعتيادي:'
      : 'Select your current term courses while complying with normal credit load limits:';
  String get totalCreditsSelected => isArabic ? 'إجمالي الساعات المختارة' : 'Total Credits Selected';
  String get creditHours => isArabic ? 'ساعة معتمدة' : 'Credit Hours';
  String get normalLoadStatus => isArabic ? 'ضمن العبء الاعتيادي (6-19 ساعة)' : 'Within normal load (6-19 cr)';
  String get underLoadWarning => isArabic ? '⚠️ أقل من العبء الاعتيادي (أقل من 6 ساعات)' : '⚠️ Below normal load (< 6 cr)';
  String get overloadWarning => isArabic ? '⚠️ يتجاوز العبء الاعتيادي (يتطلب استثناء تخرج)' : '⚠️ Exceeds normal load (Requires graduation exception)';
  String get setupSuccessMessage => isArabic
      ? 'تم حفظ السجل الأكاديمي بنجاح وتحديث لوحة المؤشرات الأكاديمية!'
      : 'Academic profile saved successfully and dashboard updated!';
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(locale);

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
