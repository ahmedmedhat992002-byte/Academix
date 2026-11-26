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
  final String department;
  final String titleEn;
  final String titleAr;
  final String icon;
  final double collegeCoveragePercent;
  final List<String> collegeCoveredSkills;
  final List<String> marketGapSkills;
  final List<MicroTopicRecommendation> recommendedMicroTopics;

  const CareerJobProfile({
    required this.id,
    this.department = 'MIS',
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
  final String type; // 'YouTube', 'Course', 'Lab', 'Article'
  final String platform;
  final String targetSkill;
  final String url;

  const MicroTopicRecommendation({
    required this.titleEn,
    required this.titleAr,
    required this.durationMinutes,
    required this.type,
    required this.platform,
    required this.targetSkill,
    this.url = 'https://www.youtube.com',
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
  final String department;
  final String courseCode;
  final String courseName;
  final String authorName;
  final String title;
  final int pages;
  final int upvotes;
  final String badge;
  final String summaryPreview;
  final String resourceUrl;
  bool isUpvoted;

  CrowdsourcedNoteItem({
    required this.id,
    this.department = 'MIS',
    required this.courseCode,
    required this.courseName,
    required this.authorName,
    required this.title,
    required this.pages,
    required this.upvotes,
    required this.badge,
    this.summaryPreview = '',
    this.resourceUrl = '',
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

  // Real Career Job Profiles & YouTube Course Links per Specialization
  static const List<CareerJobProfile> careerProfiles = [
    // ==========================================
    // 1. MIS (Business Information Systems)
    // ==========================================
    CareerJobProfile(
      id: 'data_analyst',
      department: 'MIS',
      titleEn: 'Business & Data Intelligence Analyst',
      titleAr: 'محلل بيانات وذكاء الأعمال (Data & BI Analyst)',
      icon: '📊',
      collegeCoveragePercent: 0.70,
      collegeCoveredSkills: [
        'Relational Databases & SQL (MIS303)',
        'Business Statistics & Probabilities (BUS201, BUS204)',
        'Decision Support Systems (MIS404)',
        'Systems Analysis & Design (MIS301)',
      ],
      marketGapSkills: [
        'Power BI DAX & Interactive Dashboards',
        'Python for Data Science (Pandas, NumPy)',
        'ETL Data Pipelines & BigQuery',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'SQL Full Course for Data Analysis (freeCodeCamp)',
          titleAr: 'كورس SQL كامل لتحليل البيانات واستخراج التقارير',
          durationMinutes: 240,
          type: 'YouTube',
          platform: 'YouTube • freeCodeCamp',
          targetSkill: 'Advanced SQL & Data Queries',
          url: 'https://www.youtube.com/watch?v=HXV3zeRR3h4',
        ),
        MicroTopicRecommendation(
          titleEn: 'Power BI Complete Course 2024 (Edureka)',
          titleAr: 'دورة Power BI الشاملة لبناء لوحات القيادة التفاعلية',
          durationMinutes: 180,
          type: 'YouTube',
          platform: 'YouTube • Edureka',
          targetSkill: 'Power BI DAX & Data Modeling',
          url: 'https://www.youtube.com/watch?v=3u7MQz1EyPY',
        ),
        MicroTopicRecommendation(
          titleEn: 'Python for Beginners & Data Analysis (Mosh)',
          titleAr: 'كورس بايثون لتحليل البيانات ومكتبات Pandas',
          durationMinutes: 60,
          type: 'YouTube',
          platform: 'YouTube • Programming with Mosh',
          targetSkill: 'Python Pandas & Data Cleaning',
          url: 'https://www.youtube.com/watch?v=LHBE6Q9XlzI',
        ),
        MicroTopicRecommendation(
          titleEn: 'Google Data Analytics Professional Certificate',
          titleAr: 'شهادة جوجل الاحترافية لتحليل البيانات المعتمدة',
          durationMinutes: 300,
          type: 'Course',
          platform: 'Coursera • Google',
          targetSkill: 'End-to-End Business Analytics',
          url: 'https://www.coursera.org/professional-certificates/google-data-analytics',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'systems_analyst',
      department: 'MIS',
      titleEn: 'Systems Analyst & Solutions Architect',
      titleAr: 'محلل نظم وتصميم برمجيات (Systems Analyst)',
      icon: '💻',
      collegeCoveragePercent: 0.75,
      collegeCoveredSkills: [
        'Systems Analysis & Design (MIS301)',
        'Database Management Systems (MIS303)',
        'Web Applications & E-Business (MIS304)',
        'Information Systems Security (MIS405)',
      ],
      marketGapSkills: [
        'UML 2.0 & Agile User Stories',
        'RESTful API Architecture & Postman',
        'Cloud Infrastructure & CI/CD Pipelines',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'CS50 Introduction to Computer Science (Harvard)',
          titleAr: 'كورس علوم الحاسب الأقوى عالمياً من جامعة هارفارد',
          durationMinutes: 150,
          type: 'YouTube',
          platform: 'YouTube • Harvard University',
          targetSkill: 'Algorithmic Thinking & Software Architecture',
          url: 'https://www.youtube.com/watch?v=8mAITcNt710',
        ),
        MicroTopicRecommendation(
          titleEn: 'Database Systems Full Course (Knowledge Gate)',
          titleAr: 'شرح منظومة قواعد البيانات ونظم الإدارة الشامل',
          durationMinutes: 120,
          type: 'YouTube',
          platform: 'YouTube • Knowledge Gate',
          targetSkill: 'RDBMS Architecture & Query Optimization',
          url: 'https://www.youtube.com/watch?v=kBdlM6hNDAE',
        ),
        MicroTopicRecommendation(
          titleEn: 'UML 2.0 Class & Sequence Diagrams Masterclass',
          titleAr: 'احتراف رسم مخططات UML وتحليل المتطلبات البرمجية',
          durationMinutes: 45,
          type: 'YouTube',
          platform: 'YouTube • Derek Banas',
          targetSkill: 'UML & System Modeling',
          url: 'https://www.youtube.com/watch?v=1KZsX7YgVfA',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'erp_consultant',
      department: 'MIS',
      titleEn: 'ERP & SAP Functional Consultant',
      titleAr: 'استشاري نظم تخطيط المؤسسات (ERP / SAP Consultant)',
      icon: '💼',
      collegeCoveragePercent: 0.68,
      collegeCoveredSkills: [
        'Accounting Information Systems (ACC304)',
        'Operations Management (MGT202)',
        'Organizational Behavior (MGT102)',
        'E-Business Infrastructure (MIS304)',
      ],
      marketGapSkills: [
        'SAP S/4HANA Module Configuration',
        'Odoo 17 Enterprise Workflow Automation',
        'Business Process Mapping (BPMN)',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'SAP S/4HANA Beginner to Pro Crash Course',
          titleAr: 'دورة مدخل ومفاهيم نظام SAP للمؤسسات الحديثة',
          durationMinutes: 90,
          type: 'YouTube',
          platform: 'YouTube • ERP Training Academy',
          targetSkill: 'SAP Navigation & MM/SD Modules',
          url: 'https://www.youtube.com/watch?v=Vz2H6s6x29g',
        ),
        MicroTopicRecommendation(
          titleEn: 'Odoo 17 Functional Implementation Essentials',
          titleAr: 'تطبيق وإدارة دورات العمل عبر نظام Odoo المفتوح',
          durationMinutes: 60,
          type: 'YouTube',
          platform: 'YouTube • Odoo Official',
          targetSkill: 'Odoo ERP Supply & Accounting Flow',
          url: 'https://www.youtube.com/watch?v=LqN6m6EwBfk',
        ),
      ],
    ),

    // ==========================================
    // 2. Accounting (المحاسبة)
    // ==========================================
    CareerJobProfile(
      id: 'corp_accountant',
      department: 'Accounting',
      titleEn: 'Corporate Accountant & Financial Controller',
      titleAr: 'محاسب شركات ومراقب مالي (Corporate Accountant)',
      icon: '📑',
      collegeCoveragePercent: 0.78,
      collegeCoveredSkills: [
        'Principles of Accounting 1 & 2 (ACC101, ACC102)',
        'Intermediate Accounting (ACC201, ACC202)',
        'Cost Accounting & Control (ACC301)',
        'Corporate Accounting (ACC302)',
      ],
      marketGapSkills: [
        'Financial Modeling in Microsoft Excel',
        'IFRS International Accounting Standards',
        'QuickBooks & Cloud Accounting Software',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Financial Accounting Full Course (Accounting Stuff)',
          titleAr: 'كورس المحاسبة المالية الشامل من البداية للاحتراف',
          durationMinutes: 180,
          type: 'YouTube',
          platform: 'YouTube • Accounting Stuff',
          targetSkill: 'Journal Entries & Balance Sheet Mastery',
          url: 'https://www.youtube.com/watch?v=yYX4bvQSqbo',
        ),
        MicroTopicRecommendation(
          titleEn: 'Advanced Excel for Accounting & Financial Modeling',
          titleAr: 'إكسيل المتقدم للمحاسبين والنمذجة المالية الدقيقة',
          durationMinutes: 120,
          type: 'YouTube',
          platform: 'YouTube • freeCodeCamp',
          targetSkill: 'Advanced VLOOKUP, INDEX/MATCH, Financial Formulas',
          url: 'https://www.youtube.com/watch?v=Opddoxq_q7Y',
        ),
        MicroTopicRecommendation(
          titleEn: 'Managerial & Cost Accounting Crash Course',
          titleAr: 'شرح محاسبة التكاليف والمحاسبة الإدارية التطبيقية',
          durationMinutes: 90,
          type: 'YouTube',
          platform: 'YouTube • Farhat Accounting Lectures',
          targetSkill: 'Job Costing & CVP Analysis',
          url: 'https://www.youtube.com/watch?v=iWzL9h0gJ04',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'auditor_tax',
      department: 'Accounting',
      titleEn: 'External Auditor & Tax Consultant',
      titleAr: 'مراجع حسابات ومستشار ضرائب (Auditor & Tax Advisor)',
      icon: '🔍',
      collegeCoveragePercent: 0.72,
      collegeCoveredSkills: [
        'Auditing Principles & Ethics (ACC401)',
        'Advanced Auditing (ACC404)',
        'Tax Accounting (ACC303)',
        'Commercial Law & Regulations (LAW201)',
      ],
      marketGapSkills: [
        'ISA International Standards on Auditing',
        'Corporate Tax Planning & Value Added Tax (VAT)',
        'Audit Sampling & Risk Assessment Procedures',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Auditing & Assurance Services Complete Course',
          titleAr: 'كورس المراجعة وخدمات التأكيد والتحقق المالي',
          durationMinutes: 110,
          type: 'YouTube',
          platform: 'YouTube • CPA Review Lectures',
          targetSkill: 'Audit Risk Model & Substantive Testing',
          url: 'https://www.youtube.com/watch?v=kYv9qQeR3mQ',
        ),
        MicroTopicRecommendation(
          titleEn: 'IFRS Standards in Action (ACCA Global Series)',
          titleAr: 'شرح معايير التقارير المالية الدولية IFRS المعتمدة',
          durationMinutes: 75,
          type: 'YouTube',
          platform: 'YouTube • ACCA Global',
          targetSkill: 'IFRS 15, IFRS 16 & Revenue Recognition',
          url: 'https://www.youtube.com/watch?v=M5Vv1XkXk3c',
        ),
      ],
    ),

    // ==========================================
    // 3. Marketing (التسويق)
    // ==========================================
    CareerJobProfile(
      id: 'digital_marketing',
      department: 'Marketing',
      titleEn: 'Digital Marketing & Growth Strategist',
      titleAr: 'استراتيجي تسويق رقمي ونمو (Digital Marketing Specialist)',
      icon: '🚀',
      collegeCoveragePercent: 0.74,
      collegeCoveredSkills: [
        'Principles of Marketing (MKT201)',
        'Marketing Research & Insights (MKT302)',
        'Consumer Behavior (MKT303)',
        'Marketing Communications & Advertising (MKT304)',
      ],
      marketGapSkills: [
        'Performance Marketing (Meta Ads & TikTok Ads)',
        'Google Search & Display Ads Optimization',
        'Google Analytics 4 (GA4) Tracking & Funnels',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Digital Marketing Full Course 2024 (Simplilearn)',
          titleAr: 'دورة التسويق الرقمي المتكاملة وأسرار الحملات الإعلانية',
          durationMinutes: 240,
          type: 'YouTube',
          platform: 'YouTube • Simplilearn',
          targetSkill: 'SEO, SEM, PPC & Content Strategy',
          url: 'https://www.youtube.com/watch?v=nU-IIXBWlS4',
        ),
        MicroTopicRecommendation(
          titleEn: 'Meta Ads Manager Mastery: Facebook & Instagram',
          titleAr: 'إدارة إعلانات ميتا وفيسبوك وانستجرام لتحقيق أعلى عائد ROAS',
          durationMinutes: 90,
          type: 'YouTube',
          platform: 'YouTube • Media Buying Academy',
          targetSkill: 'Audience Targeting & Pixel Conversion',
          url: 'https://www.youtube.com/watch?v=Z5rM_yZqO4s',
        ),
        MicroTopicRecommendation(
          titleEn: 'Google Digital Marketing & E-Commerce Certificate',
          titleAr: 'شهادة جوجل المهنية في التسويق الرقمي والتجارة',
          durationMinutes: 300,
          type: 'Course',
          platform: 'Coursera • Google',
          targetSkill: 'Omnichannel Marketing & Email Marketing',
          url: 'https://www.coursera.org/professional-certificates/google-digital-marketing-ecommerce',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'brand_strategist',
      department: 'Marketing',
      titleEn: 'Brand Strategist & Market Research Lead',
      titleAr: 'مدير هوية العلامة التجارية وبحوث السوق (Brand Strategist)',
      icon: '🎯',
      collegeCoveragePercent: 0.76,
      collegeCoveredSkills: [
        'Marketing Research (MKT302)',
        'Strategic Marketing (MKT401)',
        'Service Marketing (MKT301)',
        'International Marketing (MKT402)',
      ],
      marketGapSkills: [
        'Brand Equity Measurement & Positioning',
        'Qualitative Market Focus Groups & Sentiment Analysis',
        'Customer Journey Mapping & NPS Optimization',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Brand Strategy Fundamentals (Wharton School)',
          titleAr: 'أسس استراتيجية البراند وبناء القيمة من كلية وارتون',
          durationMinutes: 70,
          type: 'YouTube',
          platform: 'YouTube • Wharton Business',
          targetSkill: 'Brand Positioning & Identity Blueprint',
          url: 'https://www.youtube.com/watch?v=5Uf2k7SsmL8',
        ),
        MicroTopicRecommendation(
          titleEn: 'Consumer Psychology & Decision Making (Harvard)',
          titleAr: 'سيكولوجية المستهلك ودوافع الشراء واتخاذ القرار',
          durationMinutes: 60,
          type: 'YouTube',
          platform: 'YouTube • Harvard Business Publishing',
          targetSkill: 'Cognitive Biases in Marketing',
          url: 'https://www.youtube.com/watch?v=gT1mX_e9wJw',
        ),
      ],
    ),

    // ==========================================
    // 4. Management (إدارة الأعمال)
    // ==========================================
    CareerJobProfile(
      id: 'project_manager',
      department: 'Management',
      titleEn: 'Agile Project Manager & Scrum Master',
      titleAr: 'مدير مشاريع معتمد (PMP / Agile Scrum Master)',
      icon: '📌',
      collegeCoveragePercent: 0.72,
      collegeCoveredSkills: [
        'Principles of Management 1 & 2 (MGT101, MGT102)',
        'Human Resource Management (MGT201)',
        'Strategic Management (MGT401)',
        'Operations Management (MGT202)',
      ],
      marketGapSkills: [
        'Jira Software & Agile Sprint Ceremonies',
        'PMP Project Life Cycle (PMBOK 7th Edition)',
        'Risk Management & Budget Allocation Matrix',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Google Project Management Professional Certificate',
          titleAr: 'شهادة إدارة المشاريع الاحترافية من شركة جوجل',
          durationMinutes: 200,
          type: 'Course',
          platform: 'Coursera • Google',
          targetSkill: 'Project Initiation, Planning & Documentation',
          url: 'https://www.youtube.com/watch?v=q6tC5XmKq2E',
        ),
        MicroTopicRecommendation(
          titleEn: 'Agile & Scrum Full Course in 2 Hours (freeCodeCamp)',
          titleAr: 'كورس ميثودولوجيا أجايل وسكروم لإدارة فرق العمل',
          durationMinutes: 120,
          type: 'YouTube',
          platform: 'YouTube • freeCodeCamp',
          targetSkill: 'User Stories, Backlog Grooming, Retrospectives',
          url: 'https://www.youtube.com/watch?v=2Vt7Ik8Ubl8',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'supply_chain',
      department: 'Management',
      titleEn: 'Supply Chain & Operations Director',
      titleAr: 'مدير سلاسل الإمداد والعمليات (Supply Chain Manager)',
      icon: '🚢',
      collegeCoveragePercent: 0.69,
      collegeCoveredSkills: [
        'Production & Operations (MGT202)',
        'Materials Management & Purchasing (MGT301)',
        'Business Statistics (BUS201)',
        'Quantitative Analysis for Business (BUS204)',
      ],
      marketGapSkills: [
        'Lean Six Sigma Process Improvement (DMAIC)',
        'Logistics & Warehouse Management Systems (WMS)',
        'Demand Forecasting & Inventory Safety Stock',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Supply Chain Fundamentals (MIT OpenCourseWare)',
          titleAr: 'أسس إدارة سلاسل الإمداد واللوجستيات من جامعة MIT',
          durationMinutes: 110,
          type: 'YouTube',
          platform: 'YouTube • MIT OCW',
          targetSkill: 'Network Design & EOQ Inventory Control',
          url: 'https://www.youtube.com/watch?v=l_aKx1V3G8I',
        ),
        MicroTopicRecommendation(
          titleEn: 'Lean Six Sigma Principles & Quality Control',
          titleAr: 'مبادئ اللين وسيكس سيجما لضبط الجودة ومنع الهدر',
          durationMinutes: 65,
          type: 'YouTube',
          platform: 'YouTube • Lean Training Academy',
          targetSkill: 'Root Cause Analysis & Kanban Implementation',
          url: 'https://www.youtube.com/watch?v=6v9fF3YxZ4o',
        ),
      ],
    ),

    // ==========================================
    // 5. Finance (التمويل والاستثمار)
    // ==========================================
    CareerJobProfile(
      id: 'investment_analyst',
      department: 'Finance',
      titleEn: 'Investment Banking & Equity Research Analyst',
      titleAr: 'محلل استثمار وأوراق مالية (Investment Analyst)',
      icon: '📈',
      collegeCoveragePercent: 0.73,
      collegeCoveredSkills: [
        'Financial Management 1 & 2 (FIN301, FIN302)',
        'Investment Analysis & Portfolio Management (FIN401)',
        'Financial Institutions & Markets (FIN303)',
        'Managerial Economics (ECN301)',
      ],
      marketGapSkills: [
        'Discounted Cash Flow (DCF) Financial Valuation',
        'Bloomberg Terminal & Refinitiv Eikon Navigation',
        'M&A Financial Modeling (Mergers & Acquisitions)',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Corporate Finance Masterclass (Prof. Damodaran / NYU)',
          titleAr: 'محاضرات تمويل الشركات والتقييم - بروفيسور أسواث داموداران',
          durationMinutes: 140,
          type: 'YouTube',
          platform: 'YouTube • NYU Stern',
          targetSkill: 'Cost of Capital (WACC) & Company Valuation',
          url: 'https://www.youtube.com/watch?v=jW9tX7mHq7c',
        ),
        MicroTopicRecommendation(
          titleEn: 'Financial Modeling & Valuation Complete Course',
          titleAr: 'كورس النمذجة والتقييم المالي الشامل على إكسيل',
          durationMinutes: 160,
          type: 'YouTube',
          platform: 'YouTube • freeCodeCamp',
          targetSkill: 'Three-Statement Financial Models & DCF',
          url: 'https://www.youtube.com/watch?v=fTGkKqW9sYg',
        ),
      ],
    ),
    CareerJobProfile(
      id: 'fintech_risk',
      department: 'Finance',
      titleEn: 'FinTech & Credit Risk Management Consultant',
      titleAr: 'أخصائي تكنولوجيا مالية وإدارة مخاطر الائتمان (FinTech Analyst)',
      icon: '💳',
      collegeCoveragePercent: 0.70,
      collegeCoveredSkills: [
        'Risk Management & Insurance (FIN402)',
        'Commercial Banking (FIN304)',
        'International Finance (FIN403)',
        'Accounting Information Systems (ACC304)',
      ],
      marketGapSkills: [
        'Credit Scoring Algorithms & Machine Learning',
        'Open Banking APIs & Payment Gateway Rails',
        'Regulatory Compliance (AML & Basel III)',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'FinTech Revolution & Digital Banking Disruption',
          titleAr: 'ثورة التكنولوجيا المالية وأنظمة المدفوعات الرقمية',
          durationMinutes: 80,
          type: 'YouTube',
          platform: 'YouTube • Oxford University Online',
          targetSkill: 'Decentralized Finance & Open Banking',
          url: 'https://www.youtube.com/watch?v=bBC-nXj3Ng4',
        ),
      ],
    ),

    // ==========================================
    // 6. E-Commerce (التجارة الإلكترونية)
    // ==========================================
    CareerJobProfile(
      id: 'ecommerce_manager',
      department: 'E-Commerce',
      titleEn: 'E-Commerce Operations & Store Growth Manager',
      titleAr: 'مدير عمليات ونمو المتاجر الإلكترونية (E-Commerce Manager)',
      icon: '🛍️',
      collegeCoveragePercent: 0.77,
      collegeCoveredSkills: [
        'Introduction to E-Commerce (ECM301)',
        'E-Commerce Technologies (ECM302)',
        'E-Commerce Law & Ethics (ECM303)',
        'E-Supply Chain Management (ECM401)',
      ],
      marketGapSkills: [
        'Shopify Plus & WooCommerce Store Architecture',
        'Conversion Rate Optimization (CRO) & A/B Testing',
        'Cross-border Logistics & Fulfillment by Amazon (FBA)',
      ],
      recommendedMicroTopics: [
        MicroTopicRecommendation(
          titleEn: 'Shopify Store Building & Scaling to 7-Figures',
          titleAr: 'بناء وتوسيع متجر شوبيفاي احترافي متكامل',
          durationMinutes: 120,
          type: 'YouTube',
          platform: 'YouTube • Shopify Academy',
          targetSkill: 'Theme Customization & App Integrations',
          url: 'https://www.youtube.com/watch?v=m4kC6bW9k4A',
        ),
        MicroTopicRecommendation(
          titleEn: 'Payment Gateways & Fraud Prevention for E-Commerce',
          titleAr: 'ربط بوابات الدفع الإلكتروني وتأمين المعاملات والفيزا',
          durationMinutes: 50,
          type: 'YouTube',
          platform: 'YouTube • Stripe / WooCommerce',
          targetSkill: 'Stripe, Paymob, 3D Secure Verification',
          url: 'https://www.youtube.com/watch?v=f9v8K7h3M9s',
        ),
        MicroTopicRecommendation(
          titleEn: 'Google UX Design for High-Converting E-Commerce',
          titleAr: 'تصميم تجربة المستخدم لرفع مبيعات المتاجر الإلكترونية',
          durationMinutes: 90,
          type: 'YouTube',
          platform: 'YouTube • Google Design Series',
          targetSkill: 'Checkout Flow Optimization & Mobile UI',
          url: 'https://www.youtube.com/watch?v=c9Wg6Cb_YlU',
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

  // Authentic Course Study Guides and Resources for Faculty Courses
  static final List<CrowdsourcedNoteItem> crowdsourcedNotes = [
    CrowdsourcedNoteItem(
      id: 'n1',
      department: 'MIS',
      courseCode: 'MIS303',
      courseName: 'Database Systems (1)',
      authorName: 'Hossam Eldien (Senior Honor)',
      title: 'ملخص شامل لجميع استعلامات SQL والـ Normalization في 14 صفحة',
      pages: 14,
      upvotes: 184,
      badge: 'Top Rated 🔥',
      summaryPreview: '• استعلامات SELECT، JOIN، GROUP BY، ومفاهيم المفاتيح الأساسية (PK, FK).\n• خطوات التسوية Normalization من 1NF إلى 3NF مع أمثلة جداول عملية.\n• تمارين وحلول امتحانات الميدترم والفاينال للأعوام السابقة.',
      resourceUrl: 'https://en.wikipedia.org/wiki/SQL',
    ),
    CrowdsourcedNoteItem(
      id: 'n2',
      department: 'MIS',
      courseCode: 'MIS304',
      courseName: 'E-Business Systems',
      authorName: 'EELU Faculty Study Group',
      title: 'مراجعة نماذج الأعمال الإلكترونية B2B و B2C والبنية التحتية السحابية',
      pages: 12,
      upvotes: 165,
      badge: 'Verified Faculty Pick ⭐',
      summaryPreview: '• المقارنة بين نماذج الأعمال B2B, B2C, C2C و B2G.\n• البنية التحتية لتطبيقات الويب، بروتوكولات التشفير SSL/TLS وبوابات الدفع.\n• دراسة حالة تطبيقية على سلاسل إمداد التجارة الإلكترونية.',
      resourceUrl: 'https://en.wikipedia.org/wiki/Electronic_business',
    ),
    CrowdsourcedNoteItem(
      id: 'n3',
      department: 'Accounting',
      courseCode: 'ACC201',
      courseName: 'Intermediate Accounting (1)',
      authorName: 'Nouran Karim',
      title: 'خريطة ذهنية ومسائل محلولة في التسويات الجردية وقائمة الدخل',
      pages: 9,
      upvotes: 142,
      badge: 'Honor Student Pick ⭐',
      summaryPreview: '• قيود اليومية وميزان المراجعة والتسويات الجردية للمصروفات والإيرادات.\n• حساب إهلاك الأصول الثابتة (القسط الثابت والمتناقص).\n• إعداد القوائم المالية وفق المعايير المحاسبية المعتمدة.',
      resourceUrl: 'https://en.wikipedia.org/wiki/Financial_accounting',
    ),
    CrowdsourcedNoteItem(
      id: 'n4',
      department: 'Accounting',
      courseCode: 'ACC301',
      courseName: 'Cost Accounting',
      authorName: 'Ahmed Tarek (CPA Candidate)',
      title: 'كبسولة محاسبة التكاليف: الأوامر الإنتاجية وتكلفة المراحل في 10 صفحات',
      pages: 10,
      upvotes: 119,
      badge: 'Exam Booster 🚀',
      summaryPreview: '• تصنيف التكاليف (مباشرة، غير مباشرة، ثابتة، متغيرة).\n• تحليل نقطة التعادل (CVP Analysis) وهامش الأمان.\n• نظام تكاليف الأوامر ونظام تكاليف المراحل ونقطة التعادل.',
      resourceUrl: 'https://en.wikipedia.org/wiki/Cost_accounting',
    ),
    CrowdsourcedNoteItem(
      id: 'n5',
      department: 'Management',
      courseCode: 'MGT201',
      courseName: 'Human Resources Management',
      authorName: 'Khaled Mansour',
      title: 'كبسولة مراجعة ليلة الامتحان: تخطيط الموارد البشرية وتقييم الأداء',
      pages: 11,
      upvotes: 98,
      badge: 'Exam Booster 🚀',
      summaryPreview: '• دورة إدارة الموارد البشرية: الاستقطاب، الاختيار والتعيين.\n• طرق تقييم أداء العاملين ونظم التحفيز والمكافآت.\n• أسئلة الامتحانات المتوقعة (اختيار من متعدد وحالات تطبيقية).',
      resourceUrl: 'https://en.wikipedia.org/wiki/Human_resource_management',
    ),
    CrowdsourcedNoteItem(
      id: 'n6',
      department: 'Finance',
      courseCode: 'FIN301',
      courseName: 'Financial Management',
      authorName: 'Sarah Mahmoud',
      title: 'ملخص قوانين الإدارة المالية: القيمة الزمنية للنقود وحساب تكلفة رأس المال (WACC)',
      pages: 8,
      upvotes: 136,
      badge: 'Essential Formula Sheet 📐',
      summaryPreview: '• قوانين القيمة الحالية والمستقبلية (PV, FV) والتدفقات النقدية السنوية.\n• تقييم المشاريع الاستثمارية: صافي القيمة الحالية (NPV) ومعدل العائد الداخلي (IRR).\n• حساب تكلفة رأس المال المرجح (WACC) وهيكل التمويل الأمثل.',
      resourceUrl: 'https://en.wikipedia.org/wiki/Financial_management',
    ),
    CrowdsourcedNoteItem(
      id: 'n7',
      department: 'Marketing',
      courseCode: 'MKT201',
      courseName: 'Principles of Marketing',
      authorName: 'Mariam Adel',
      title: 'ملخص استراتيجية التسويق: المزيج التسويقي (4Ps) وتجزئة السوق (STP)',
      pages: 10,
      upvotes: 124,
      badge: 'Top Rated 🔥',
      summaryPreview: '• نموذج تجزئة السوق، الاستهداف، والتموضع (Segmentation, Targeting, Positioning).\n• عناصر المزيج التسويقي الأربعة: المنتج، السعر، التوزيع، والترويج.\n• تحليل سلوك المستهلك ودوافع الشراء والعوامل المؤثرة.',
      resourceUrl: 'https://en.wikipedia.org/wiki/Marketing',
    ),
  ];
}
