enum CourseNature {
  practical, // عملي وكودينج
  quantitative, // رياضي ومحاسبي ومسائل
  theoretical, // نظري وإداري ومفاهيم
}

extension CourseNatureX on CourseNature {
  String localizedName(bool isArabic) {
    switch (this) {
      case CourseNature.practical:
        return isArabic ? 'عملي وبرمجي' : 'Practical & Coding';
      case CourseNature.quantitative:
        return isArabic ? 'رياضي وتحليلي' : 'Quantitative & Math';
      case CourseNature.theoretical:
        return isArabic ? 'نظري ومفاهيمي' : 'Theoretical & Management';
    }
  }
}

class QuizQuestion {
  final String questionEn;
  final String questionAr;
  final List<String> optionsEn;
  final List<String> optionsAr;
  final int correctIndex;
  final String explanationEn;
  final String explanationAr;

  const QuizQuestion({
    required this.questionEn,
    required this.questionAr,
    required this.optionsEn,
    required this.optionsAr,
    required this.correctIndex,
    required this.explanationEn,
    required this.explanationAr,
  });

  String getQuestion(bool isArabic) => isArabic ? questionAr : questionEn;
  List<String> getOptions(bool isArabic) => isArabic ? optionsAr : optionsEn;
  String getExplanation(bool isArabic) => isArabic ? explanationAr : explanationEn;
}

class AssignmentTaskMilestone {
  final String dayLabel;
  final String titleEn;
  final String titleAr;
  final String descriptionEn;
  final String descriptionAr;
  final int estimatedHours;
  bool isCompleted;

  AssignmentTaskMilestone({
    required this.dayLabel,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.estimatedHours,
    this.isCompleted = false,
  });
}

class CareerJobProfile {
  final String id;
  final String titleEn;
  final String titleAr;
  final String icon;
  final double collegeCoveragePercent;
  final List<String> collegeCoveredSkills;
  final List<String> marketGapSkills;
  final List<MicroTopicRecommendation> recommendedMicroTopics;

  const CareerJobProfile({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.icon,
    required this.collegeCoveragePercent,
    required this.collegeCoveredSkills,
    required this.marketGapSkills,
    required this.recommendedMicroTopics,
  });
}

class MicroTopicRecommendation {
  final String titleEn;
  final String titleAr;
  final int durationMinutes;
  final String type; // 'Video', 'Article', 'Lab'
  final String platform;
  final String targetSkill;

  const MicroTopicRecommendation({
    required this.titleEn,
    required this.titleAr,
    required this.durationMinutes,
    required this.type,
    required this.platform,
    required this.targetSkill,
  });
}

class PeerStudentMatch {
  final String name;
  final String avatar;
  final String year;
  final String strongInEn;
  final String strongInAr;
  final String needsHelpInEn;
  final String needsHelpInAr;
  final double compatibilityPercent;

  const PeerStudentMatch({
    required this.name,
    required this.avatar,
    required this.year,
    required this.strongInEn,
    required this.strongInAr,
    required this.needsHelpInEn,
    required this.needsHelpInAr,
    required this.compatibilityPercent,
  });
}

class CrowdsourcedNoteItem {
  final String id;
  final String courseCode;
  final String courseName;
  final String authorName;
  final String title;
  final int pages;
  final int upvotes;
  final String badge;
  bool isUpvoted;

  CrowdsourcedNoteItem({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.authorName,
    required this.title,
    required this.pages,
    required this.upvotes,
    required this.badge,
    this.isUpvoted = false,
  });
}

class AcademicCopilotRepository {
  // Pre-configured Lecture Quiz Simulator (EELU curriculum questions)
  static final Map<String, List<QuizQuestion>> courseQuizzes = {
    'MIS303': [
      const QuizQuestion(
        questionEn: 'Which SQL clause is used to filter records based on group aggregate values?',
        questionAr: 'أي جملة في لغة SQL تُستخدم لتصفية السجلات بناءً على قيم التجميع (Group Aggregates)؟',
        optionsEn: ['WHERE', 'HAVING', 'GROUP BY', 'ORDER BY'],
        optionsAr: ['WHERE', 'HAVING', 'GROUP BY', 'ORDER BY'],
        correctIndex: 1,
        explanationEn: 'HAVING filters aggregated groups, while WHERE filters individual rows prior to grouping.',
        explanationAr: 'جملة HAVING تُستخدم لتصفية المجموعات المجمعة، بينما WHERE تُصفّي الصفوف الفردية قبل التجميع.',
      ),
      const QuizQuestion(
        questionEn: 'What is the primary objective of Database Normalization to 3NF?',
        questionAr: 'ما هو الهدف الأساسي من عملية تسوية قواعد البيانات إلى الشكل الطبيعي الثالث (3NF)؟',
        optionsEn: ['Increase data redundancy', 'Eliminate transitive functional dependency', 'Add more indexes', 'Speed up file exports'],
        optionsAr: ['زيادة تكرار البيانات', 'إزالة الاعتمادية المتعدية (Transitive Dependency)', 'إضافة فهارس أكثر', 'تسريع تصدير الملفات'],
        correctIndex: 1,
        explanationEn: '3NF removes transitive functional dependencies on non-prime attributes.',
        explanationAr: 'الشكل الطبيعي الثالث يزيل الاعتمادية الوظيفية المتعدية للمحددات غير الرئيسية لمنع التكرار.',
      ),
      const QuizQuestion(
        questionEn: 'Which join returns all rows from the left table, and matching rows from the right table?',
        questionAr: 'أي نوع من أنواع الـ JOIN يُرجع جميع الصفوف من الجدول الأيسر والصفوف المطابقة فقط من الجدول الأيمن؟',
        optionsEn: ['INNER JOIN', 'FULL OUTER JOIN', 'LEFT JOIN', 'CROSS JOIN'],
        optionsAr: ['INNER JOIN', 'FULL OUTER JOIN', 'LEFT JOIN', 'CROSS JOIN'],
        correctIndex: 2,
        explanationEn: 'LEFT JOIN returns all left table records and matched right records, filling NULL if no match.',
        explanationAr: 'الـ LEFT JOIN يُرجع جميع سجلات الجدول الأيسر ومطابقاتها من الأيمن، ويضع NULL في حال عدم وجود تطابق.',
      ),
      const QuizQuestion(
        questionEn: 'What does ACID stand for in Database Transaction Management?',
        questionAr: 'إلى ماذا يرمز اختصار ACID في إدارة معاملات قواعد البيانات؟',
        optionsEn: [
          'Atomicity, Consistency, Isolation, Durability',
          'Access, Control, Integrity, Data',
          'Automated, Concurrent, Indexed, Distributed',
          'Action, Commit, Instance, Definition'
        ],
        optionsAr: [
          'الذرية، الاتساق، العزل، والاستمرارية (Atomicity, Consistency, Isolation, Durability)',
          'الوصول، التحكم، النزاهة، والبيانات',
          'الآلية، التزامن، الفهرسة، والتوزيع',
          'الإجراء، الحفظ، العينة، والتعريف'
        ],
        correctIndex: 0,
        explanationEn: 'ACID properties guarantee safe and reliable transaction processing in RDBMS.',
        explanationAr: 'خصائص ACID تضمن تنفيذ المعاملات بدقة وموثوقية في أنظمة قواعد البيانات العلائقية.',
      ),
    ],
  };

  // Career Job Profiles in Business & Information Systems
  static const List<CareerJobProfile> careerProfiles = [
    CareerJobProfile(
      id: 'data_analyst',
      titleEn: 'Business & Data Intelligence Analyst',
      titleAr: 'محلل بيانات وذكاء الأعمال (Data & BI Analyst)',
      icon: '📊',
      collegeCoveragePercent: 0.65,
      collegeCoveredSkills: [
        'Relational Databases (SQL - MIS303)',
        'Business Statistics (BUS201, BUS204)',
        'Decision Support Systems (MIS404)',
        'Managerial Economics (ECN301)',
      ],
      marketGapSkills: [
        'Power BI DAX & Advanced Dashboards',
        'Python for Data Science (Pandas & NumPy)',
        'Data Cleaning with ETL Pipelines',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Mastering Power BI DAX in 20 Minutes',
          titleAr: 'إتقان دوال DAX في Power BI في 20 دقيقة',
          durationMinutes: 20,
          type: 'Video',
          platform: 'YouTube & EELU Lab',
          targetSkill: 'Power BI DAX',
        ),
        MicroTopicRecommendation(
          titleEn: 'Python Pandas Quickstart for Business Analysts',
          titleAr: 'بداية سريعة مع مكتبة Pandas لمحللي الأعمال',
          durationMinutes: 25,
          type: 'Lab',
          platform: 'Interactive Notebook',
          targetSkill: 'Python Pandas',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'erp_consultant',
      titleEn: 'ERP / SAP Functional Consultant',
      titleAr: 'استشاري نظم تخطيط المؤسسات (ERP / SAP Consultant)',
      icon: '💼',
      collegeCoveragePercent: 0.70,
      collegeCoveredSkills: [
        'Accounting Information Systems (ACC304)',
        'E-Business Systems (MIS304)',
        'Production & Operations (MGT202)',
        'Organizational Behavior (MGT102)',
      ],
      marketGapSkills: [
        'SAP S/4HANA Navigation & Customizing',
        'Odoo ERP Business Flow Implementation',
        'Business Process Mapping (BPMN 2.0)',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'SAP Procurement Cycle in 18 Minutes',
          titleAr: 'دورة المشتريات في نظام SAP في 18 دقيقة',
          durationMinutes: 18,
          type: 'Video',
          platform: 'SAP Learning Journey',
          targetSkill: 'SAP MM Flow',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'digital_marketing',
      titleEn: 'Digital Marketing & Growth Strategist',
      titleAr: 'استراتيجي تسويق رقمي ونمو (Digital Marketing Specialist)',
      icon: '🚀',
      collegeCoveragePercent: 0.75,
      collegeCoveredSkills: [
        'Introduction to Marketing (MKT201)',
        'Marketing Research (MKT302)',
        'Introduction to E-Commerce (ECM301)',
        'Consumer Behavior (MKT303)',
      ],
      marketGapSkills: [
        'Google Ads & Meta Performance Campaigns',
        'Conversion Rate Optimization (CRO)',
        'Google Analytics 4 (GA4) Tracking',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'GA4 Event Tracking Setup in 15 Minutes',
          titleAr: 'إعداد تتبع الأحداث في Google Analytics 4 في 15 دقيقة',
          durationMinutes: 15,
          type: 'Article',
          platform: 'Google Skillshop',
          targetSkill: 'GA4 Setup',
        ),
      ],
    ),
  ];

  // Peer-to-Peer matches
  static const List<PeerStudentMatch> peerMatches = [
    PeerStudentMatch(
      name: 'Mostafa Ibrahim',
      avatar: 'assets/student_avatar.jpg',
      year: 'Senior (Year 4)',
      strongInEn: 'Programming & Web Dev (MIS302, ECM302)',
      strongInAr: 'البرمجة وتطوير الويب (A+)',
      needsHelpInEn: 'Financial Accounting & Taxation',
      needsHelpInAr: 'المحاسبة المالية والضرائب',
      compatibilityPercent: 96.0,
    ),
    PeerStudentMatch(
      name: 'Lamar Ahmed',
      avatar: 'assets/student_avatar.jpg',
      year: 'Senior (Year 4)',
      strongInEn: 'Managerial Accounting & Auditing (ACC404)',
      strongInAr: 'المحاسبة الإدارية والمراجعة (A)',
      needsHelpInEn: 'Database Systems & SQL Queries',
      needsHelpInAr: 'قواعد البيانات واستعلامات SQL',
      compatibilityPercent: 92.0,
    ),
    PeerStudentMatch(
      name: 'Omar Sherif',
      avatar: 'assets/student_avatar.jpg',
      year: 'Junior (Year 3)',
      strongInEn: 'Business Statistics & Math (BUS201)',
      strongInAr: 'الإحصاء ورياضيات الأعمال (A+)',
      needsHelpInEn: 'E-Commerce Security & Protocols',
      needsHelpInAr: 'أمن التجارة الإلكترونية',
      compatibilityPercent: 88.0,
    ),
  ];

  // Crowdsourced Top Notes
  static final List<CrowdsourcedNoteItem> crowdsourcedNotes = [
    CrowdsourcedNoteItem(
      id: 'n1',
      courseCode: 'MIS303',
      courseName: 'Database Systems (1)',
      authorName: 'Hossam Eldien (Senior Honor)',
      title: 'ملخص شامل لجميع استعلامات SQL والـ Normalization في 14 صفحة',
      pages: 14,
      upvotes: 184,
      badge: 'Top Rated 🔥',
    ),
    CrowdsourcedNoteItem(
      id: 'n2',
      courseCode: 'ACC201',
      courseName: 'Intermediate Accounting (1)',
      authorName: 'Nouran Karim',
      title: 'خريطة ذهنية ومسائل محلولة في التسويات الجردية وقائمة الدخل',
      pages: 9,
      upvotes: 142,
      badge: 'Verified Professor Pick ⭐',
    ),
    CrowdsourcedNoteItem(
      id: 'n3',
      courseCode: 'MGT201',
      courseName: 'Human Resources Management',
      authorName: 'Khaled Mansour',
      title: 'كبسولة مراجعة ليلة الامتحان: أسئلة صح وخطأ واختياري متوقعة',
      pages: 11,
      upvotes: 98,
      badge: 'Exam Booster 🚀',
    ),
  ];
}
