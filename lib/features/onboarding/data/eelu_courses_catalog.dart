import '../../../core/admin/admin_overrides_service.dart';
import 'models/academic_course.dart';

/// Complete, authentic course catalog for the Faculty of Business Studies
/// and Administration at The Egyptian E-Learning University (EELU).
/// Accounting and Management follow the new-regulation Detailed Study Plan
/// (130 credit hours each); other departments retain their legacy course tables, while their graduation target is also 130 credits.
/// Legacy tables:
/// 1. General Requirements (المتطلبات العامة)
/// 2. Faculty Core Compulsory & Elective Requirements (متطلبات الكلية)
/// 3. Management Department Requirements (متطلبات قسم الإدارة)
/// 4. E-Commerce Department Requirements (متطلبات قسم التجارة الإلكترونية)
/// 5. Finance & Investment Department Requirements (متطلبات قسم التمويل والاستثمار)
class EeluCoursesCatalog {
  static const List<AcademicCourse> allCourses = [
    // =========================================================================
    // 1. GENERAL REQUIREMENTS (المتطلبات العامة)
    // =========================================================================
    // A. Basic Skills (Compulsory - 15 C.H.)
    AcademicCourse(
      code: 'HUM101',
      nameEn: 'English Language (1)',
      nameAr: 'اللغة الإنجليزية (1)',
      credits: 3,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'HUM102',
      nameEn: 'Arabic Language',
      nameAr: 'اللغة العربية',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MIS101',
      nameEn: 'Introduction to Computers',
      nameAr: 'مقدمة عن الحاسبات',
      credits: 3,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS201',
      nameEn: 'Report Writing and Presentation',
      nameAr: 'كتابة وعرض التقارير',
      credits: 3,
      category: 'General',
      department: 'General',
      isMandatory: true,
      prerequisites: ['MIS101', 'HUM101', 'HUM102'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'HUM103',
      nameEn: 'Creative and Scientific Thinking',
      nameAr: 'التفكير الابتكاري و العلمي',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'HUM202',
      nameEn: 'Human Rights and Ethics',
      nameAr: 'حقوق الإنسان والأخلاقيات',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),

    // B. General Knowledge Restricted Electives (10 C.H.)
    AcademicCourse(
      code: 'HUM104',
      nameEn: 'Introduction to Behavioral Sciences',
      nameAr: 'مقدمة العلوم السلوكية',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
    ),
    AcademicCourse(
      code: 'HUM105',
      nameEn: 'Law and Society',
      nameAr: 'القانون والمجتمع',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
    ),
    AcademicCourse(
      code: 'HUM203',
      nameEn: 'Comparative Political Systems',
      nameAr: 'النظم السياسية المقارنة',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
    ),
    AcademicCourse(
      code: 'BUS101',
      nameEn: 'Introduction to Business',
      nameAr: 'مقدمة الأعمال',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'HUM301',
      nameEn: 'Human Geography',
      nameAr: 'الجغرافيا البشرية',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
    ),
    AcademicCourse(
      code: 'HUM302',
      nameEn: 'Contemporary Global Issues',
      nameAr: 'قضايا عالمية معاصرة',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
    ),
    AcademicCourse(
      code: 'SCI101',
      nameEn: 'Health and Society',
      nameAr: 'الصحة والمجتمع',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'SCI102',
      nameEn: 'Science and Technology',
      nameAr: 'العلم والتكنولوجيا',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'SCI201',
      nameEn: 'Introduction to Biological Sciences',
      nameAr: 'مقدمة العلوم البيولوجية',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'SCI202',
      nameEn: 'Introduction to Physical Sciences',
      nameAr: 'مقدمة العلوم الطبيعية',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'SCI301',
      nameEn: 'Environmental Studies',
      nameAr: 'دراسات بيئية',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'SCI302',
      nameEn: 'Earth and the Universe',
      nameAr: 'الأرض والكون',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: false,
      lectureHours: 2,
      exerciseHours: 1,
    ),

    // =========================================================================
    // 2. FACULTY CORE REQUIREMENTS (متطلبات الكلية - 56 C.H. Compulsory)
    // =========================================================================
    AcademicCourse(
      code: 'MGT101',
      nameEn: 'Principles of Management',
      nameAr: 'مبادئ الإدارة',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'HUM201',
      nameEn: 'English Language (2)',
      nameAr: 'اللغة الإنجليزية (2)',
      credits: 2,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['HUM101'],
      lectureHours: 2,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MGT102',
      nameEn: 'Organizational Behavior',
      nameAr: 'السلوك التنظيمي',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC101',
      nameEn: 'Principles of Accounting 1',
      nameAr: 'مبادئ المحاسبة 1',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC102',
      nameEn: 'Principles of Accounting 2',
      nameAr: 'مبادئ المحاسبة 2',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['ACC101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC201',
      nameEn: 'Intermediate Accounting (1)',
      nameAr: 'المحاسبة المتوسطة (1)',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'ACC404',
      nameEn: 'Accounting for Financial Institutions',
      nameAr: 'محاسبة المؤسسات المالية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT202',
      nameEn: 'Production and Operations Management',
      nameAr: 'إدارة الإنتاج والعمليات',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MKT201',
      nameEn: 'Introduction to Marketing',
      nameAr: 'مبادئ التسويق',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MGT201',
      nameEn: 'Human Resource Management',
      nameAr: 'إدارة الموارد البشرية',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'FIN201',
      nameEn: 'Introduction to Finance',
      nameAr: 'مبادئ التمويل',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'BUS102',
      nameEn: 'Business Mathematics',
      nameAr: 'رياضيات الأعمال',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'BUS201',
      nameEn: 'Research Methods',
      nameAr: 'مناهج البحث',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ECN101',
      nameEn: 'Microeconomics',
      nameAr: 'الاقتصاد الجزئي',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ECN102',
      nameEn: 'Macroeconomics',
      nameAr: 'الاقتصاد الكلي',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['ECN101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ECN201',
      nameEn: 'Money and Banking',
      nameAr: 'النقود والبنوك',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['ECN102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'BUS401',
      nameEn: 'Introduction to Operations Research',
      nameAr: 'مقدمة في بحوث العمليات',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['BUS201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MIS301',
      nameEn: 'Management Information Systems (1)',
      nameAr: 'نظم المعلومات الإدارية (1)',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['MIS201'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'BUS202',
      nameEn: 'Business Law',
      nameAr: 'قانون الأعمال',
      credits: 2,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),

    // Faculty Core Restricted Electives (6 C.H.)
    AcademicCourse(
      code: 'BUS203',
      nameEn: 'Entrepreneurship and Innovation',
      nameAr: 'ريادة الأعمال والابتكار',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'BUS301',
      nameEn: 'Insurance and Risk Management',
      nameAr: 'التأمين وإدارة الخطر',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: false,
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'BUS204',
      nameEn: 'Statistics (2)',
      nameAr: 'إحصاء (2)',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: false,
      prerequisites: ['BUS201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'ECN301',
      nameEn: 'Managerial Economics',
      nameAr: 'الاقتصاد الإداري',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: false,
      prerequisites: ['ECN102'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MGT306',
      nameEn: 'Entrepreneurial Organizations',
      nameAr: 'المنظمات الريادية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),

    // =========================================================================
    // 3. MANAGEMENT DEPARTMENT (قسم الإدارة - Major 24 Compulsory + 12 Elective)
    // =========================================================================
    AcademicCourse(
      code: 'MKT301',
      nameEn: 'Materials Management',
      nameAr: 'إدارة المواد',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'ECM301',
      nameEn: 'Introduction to E-Commerce',
      nameAr: 'مقدمة في التجارة الإلكترونية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MIS201'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS304',
      nameEn: 'E-Business Systems',
      nameAr: 'نظم الأعمال الإلكترونية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MIS201'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MGT301',
      nameEn: 'Organizational Change and Development',
      nameAr: 'التغيير والتطوير التنظيمي',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT302',
      nameEn: 'International Business Management',
      nameAr: 'إدارة الأعمال الدولية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['FIN101', 'MGT202'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT405',
      nameEn: 'Feasibility Study',
      nameAr: 'دراسة الجدوى',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'FIN303',
      nameEn: 'Corporate Finance',
      nameAr: 'تمويل الشركات',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['FIN101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT406',
      nameEn: 'Strategic Management',
      nameAr: 'الإدارة الاستراتيجية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT402',
      nameEn: 'Marketing Research',
      nameAr: 'بحوث التسويق',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: false,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MGT303',
      nameEn: 'Business Communications',
      nameAr: 'الاتصالات الإدارية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT304',
      nameEn: 'Total Quality Management',
      nameAr: 'إدارة الجودة الشاملة',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT401',
      nameEn: 'Project Management',
      nameAr: 'إدارة المشروعات',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT402',
      nameEn: 'Enterprise Resource Management',
      nameAr: 'إدارة موارد المؤسسة',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT403',
      nameEn: 'Strategic Competitive Analysis',
      nameAr: 'التحليل التنافسي الاستراتيجي',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT404',
      nameEn: 'Strategic Management',
      nameAr: 'الإدارة الاستراتيجية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT301'],
      lectureHours: 2,
      exerciseHours: 2,
    ),

    // =========================================================================
    // 4. E-COMMERCE & SYSTEMS (قسم التجارة الإلكترونية ونظم المعلومات)
    // =========================================================================
    AcademicCourse(
      code: 'ECM302',
      nameEn: 'Introduction to Web Programming',
      nameAr: 'مقدمة برمجة الويب',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'ECM303',
      nameEn: 'E-Commerce Programming',
      nameAr: 'مقدمة في برمجة التجارة الإلكترونية',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['MIS201'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS102',
      nameEn: 'Database Systems (1)',
      nameAr: 'قواعد البيانات (1)',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MKT403',
      nameEn: 'E-Marketing',
      nameAr: 'التسويق الإلكتروني',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'ECM305',
      nameEn: 'Legal Aspects of E-Commerce',
      nameAr: 'الجوانب القانونية في التجارة الإلكترونية',
      credits: 2,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['ECM301'],
      lectureHours: 2,
    ),
    AcademicCourse(
      code: 'ECM304',
      nameEn: 'E-Commerce Security',
      nameAr: 'أمن التجارة الإلكترونية',
      credits: 2,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['ECM301'],
      lectureHours: 2,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS103',
      nameEn: 'Management Information Systems (2)',
      nameAr: 'نظم المعلومات الإدارية (2)',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'ECM401',
      nameEn: 'Project in E-Commerce',
      nameAr: 'مشروع في التجارة الإلكترونية',
      credits: 2,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: true,
      prerequisites: ['ECM301'],
      lectureHours: 2,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'ACC304',
      nameEn: 'Accounting Information Systems',
      nameAr: 'نظم المعلومات المحاسبية',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: false,
      prerequisites: ['ACC201'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS202',
      nameEn: 'Structured Programming',
      nameAr: 'البرمجة الهيكلية',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: false,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MKT305',
      nameEn: 'Marketing Communications',
      nameAr: 'الاتصالات التسويقية',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: false,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'ECM306',
      nameEn: 'Sectorial Applications of E-Commerce',
      nameAr: 'تطبيقات قطاعية في التجارة الإلكترونية',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: false,
      prerequisites: ['ECM301'],
      lectureHours: 3,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS104',
      nameEn: 'Operating Systems',
      nameAr: 'نظم التشغيل',
      credits: 3,
      category: 'Major',
      department: 'E-Commerce',
      isMandatory: false,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      labHours: 1,
    ),

    // =========================================================================
    // 5. FINANCE & INVESTMENT (قسم التمويل والاستثمار)
    // =========================================================================
    AcademicCourse(
      code: 'FIN301',
      nameEn: 'Principles of Investment',
      nameAr: 'مبادئ الاستثمار',
      credits: 3,
      category: 'Minor',
      department: 'Finance',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'FIN302',
      nameEn: 'Financial Markets and Institutions',
      nameAr: 'الأسواق والمؤسسات المالية',
      credits: 3,
      category: 'Minor',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['ECN201'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'FIN305',
      nameEn: 'Capital Markets',
      nameAr: 'أسواق المال',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['FIN201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'FIN306',
      nameEn: 'Financial Analysis',
      nameAr: 'التحليل المالي',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['FIN201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'FIN304',
      nameEn: 'International Finance',
      nameAr: 'التمويل الدولي',
      credits: 3,
      category: 'Minor',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['FIN101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'FIN401',
      nameEn: 'Financial Statement Analysis',
      nameAr: 'تحليل القوائم المالية',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['FIN101', 'ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'FIN402',
      nameEn: 'International Financial Transactions',
      nameAr: 'المعاملات المالية والدولية',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['FIN201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT307',
      nameEn: 'Services Marketing',
      nameAr: 'تسويق الخدمات المصرفية',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: false,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'FIN307',
      nameEn: 'Management of Stock Exchange Markets',
      nameAr: 'إدارة البورصات المالية',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: false,
      prerequisites: ['FIN201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'FIN308',
      nameEn: 'Selected Topics in Finance',
      nameAr: 'موضوعات مختارة في التمويل',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: false,
      prerequisites: ['FIN201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'FIN403',
      nameEn: 'Selected Topics in Investment',
      nameAr: 'موضوعات مختارة في الاستثمار',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: false,
      prerequisites: ['FIN302'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'FIN404',
      nameEn: 'Risk Management in Finance and Investment',
      nameAr: 'إدارة مخاطر التمويل والاستثمار',
      credits: 3,
      category: 'Major',
      department: 'Finance',
      isMandatory: false,
      prerequisites: ['FIN201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),

    // =========================================================================
    // 6. MANAGEMENT INFORMATION SYSTEMS (MIS / BIS) (قسم إدارة نظم المعلومات)
    // =========================================================================
    // A. Compulsory Courses (24 C.H.)
    AcademicCourse(
      code: 'MIS302',
      nameEn: 'Structured Programming',
      nameAr: 'البرمجة الهيكلية',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS303',
      nameEn: 'Database (1)',
      nameAr: 'قواعد البيانات (1)',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS304',
      nameEn: 'E-Business',
      nameAr: 'نظم الأعمال الإلكترونية',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS201'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS306',
      nameEn: 'Advanced Structured Programming',
      nameAr: 'البرمجة الهيكلية المتقدمة',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS302'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS307',
      nameEn: 'Database (2)',
      nameAr: 'قواعد البيانات (2)',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS303'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS401',
      nameEn: 'Information Systems Analysis and Design',
      nameAr: 'تحليل وتصميم نظم المعلومات',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS301'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS402',
      nameEn: 'Information Networks',
      nameAr: 'شبكات المعلومات',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS302'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS305',
      nameEn: 'Operating Systems',
      nameAr: 'نظم التشغيل',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['MIS302'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    // B. Restricted Electives (12 C.H.)
    AcademicCourse(
      code: 'MIS308',
      nameEn: 'Advanced Operating Systems',
      nameAr: 'نظم التشغيل المتقدمة',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: false,
      prerequisites: ['MIS305'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS404',
      nameEn: 'Decision Support Systems',
      nameAr: 'نظم دعم القرار',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: false,
      prerequisites: ['MIS101'],
      lectureHours: 3,
      exerciseHours: 1,
      labHours: 0,
    ),
    AcademicCourse(
      code: 'MIS403',
      nameEn: 'Information Security',
      nameAr: 'أمن المعلومات',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: false,
      prerequisites: ['MIS302'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),
    AcademicCourse(
      code: 'MIS309',
      nameEn: 'Management Information Systems (2)',
      nameAr: 'نظم المعلومات الإدارية (2)',
      credits: 3,
      category: 'Major',
      department: 'MIS',
      isMandatory: false,
      prerequisites: ['MIS301'],
      lectureHours: 3,
      exerciseHours: 0,
      labHours: 1,
    ),

    // =========================================================================
    // 7. MARKETING DEPARTMENT (قسم التسويق)
    // =========================================================================
    // A. Compulsory Courses (24 C.H.)
    AcademicCourse(
      code: 'MKT302',
      nameEn: 'Marketing Research',
      nameAr: 'بحوث التسويق',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT304',
      nameEn: 'Selling and Sales Management',
      nameAr: 'فن البيع وإدارة المبيعات',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT401',
      nameEn: 'Global Marketing',
      nameAr: 'التسويق الدولي',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT303',
      nameEn: 'Consumer Behavior',
      nameAr: 'سلوك المستهلك',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT305',
      nameEn: 'Channels of Distribution',
      nameAr: 'منافذ التوزيع',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT306',
      nameEn: 'Marketing Communications',
      nameAr: 'الاتصالات التسويقية',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT404',
      nameEn: 'Strategic Marketing',
      nameAr: 'التسويق الاستراتيجي',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: true,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    // B. Restricted Electives (12 C.H.)
    AcademicCourse(
      code: 'MKT309',
      nameEn: 'Pricing Strategy',
      nameAr: 'إستراتيجية التسعير',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: false,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT308',
      nameEn: 'Marketing in Non-Profit Organizations',
      nameAr: 'التسويق في المنظمات غير الهادفة للربح',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: false,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'MKT403',
      nameEn: 'Selected Topics in Marketing',
      nameAr: 'موضوعات مختارة في التسويق',
      credits: 3,
      category: 'Major',
      department: 'Marketing',
      isMandatory: false,
      prerequisites: ['MKT201'],
      lectureHours: 3,
      exerciseHours: 1,
    ),

    // =========================================================================
    // 8. ACCOUNTING DEPARTMENT (قسم المحاسبة)
    // =========================================================================
    // A. Compulsory Courses (24 C.H.)
    AcademicCourse(
      code: 'ACC301',
      nameEn: 'Cost Accounting 1',
      nameAr: 'محاسبة التكاليف 1',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC401',
      nameEn: 'Auditing',
      nameAr: 'المراجعة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC302',
      nameEn: 'Managerial Accounting 1',
      nameAr: 'المحاسبة الإدارية 1',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC306',
      nameEn: 'Accounting Information Systems',
      nameAr: 'نظم المعلومات المحاسبية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC303',
      nameEn: 'Tax Accounting',
      nameAr: 'المحاسبة الضريبية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC305',
      nameEn: 'Cost Accounting 2',
      nameAr: 'محاسبة التكاليف 2',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC301'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC402',
      nameEn: 'Financial Reporting',
      nameAr: 'التقارير المالية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC304'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC304',
      nameEn: 'Advanced Financial Accounting',
      nameAr: 'المحاسبة المالية المتقدمة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    // B. Restricted Electives (12 C.H.)
    AcademicCourse(
      code: 'ACC405',
      nameEn: 'Automated Financial Accounting',
      nameAr: 'المحاسبة المالية الآلية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC306'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC307',
      nameEn: 'Advanced Managerial Accounting',
      nameAr: 'المحاسبة الإدارية المتقدمة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC302'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC309',
      nameEn: 'Governmental Accounting',
      nameAr: 'المحاسبة الحكومية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: false,
      prerequisites: ['ACC301'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'ACC310',
      nameEn: 'Accounting for Specialized Institutions',
      nameAr: 'محاسبة المنشآت المتخصصة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: false,
      prerequisites: ['ACC301'],
      lectureHours: 3,
      exerciseHours: 1,
    ),
    AcademicCourse(
      code: 'ACC403',
      nameEn: 'International Accounting',
      nameAr: 'المحاسبة الدولية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC304'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC406',
      nameEn: 'Accounting Theory',
      nameAr: 'نظرية المحاسبة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: false,
      prerequisites: ['ACC401'],
      lectureHours: 3,
      exerciseHours: 1,
    ),

    // =========================================================================
    // NEW REGULATION (Detailed Study Plan): Accounting & Management additions
    // =========================================================================
    AcademicCourse(
      code: 'MTH101',
      nameEn: 'Quantitative Methods for Business',
      nameAr: 'الأساليب الكمية للأعمال',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MKT101',
      nameEn: 'Introduction to Marketing',
      nameAr: 'مقدمة التسويق',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'HU113',
      nameEn: 'Human Rights',
      nameAr: 'حقوق الإنسان',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),
    AcademicCourse(
      code: 'FIN101',
      nameEn: 'Principles of Finance',
      nameAr: 'مبادئ التمويل',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'HU112',
      nameEn: 'Creative Thinking and Communication Skills',
      nameAr: 'التفكير الإبداعي ومهارات الاتصال',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),
    AcademicCourse(
      code: 'HU211',
      nameEn: 'Science and Technology',
      nameAr: 'العلم والتكنولوجيا',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),
    AcademicCourse(
      code: 'BIS201',
      nameEn: 'Introduction to Business Informatics',
      nameAr: 'مقدمة نظم معلومات الأعمال',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'HU201',
      nameEn: 'Business Environment and Ethics',
      nameAr: 'بيئة الأعمال والأخلاقيات',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),
    AcademicCourse(
      code: 'HU101',
      nameEn: 'Introduction to Business',
      nameAr: 'مقدمة الأعمال',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),
    AcademicCourse(
      code: 'HU111',
      nameEn: 'Technical Report Writing',
      nameAr: 'كتابة التقارير الفنية',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),
    AcademicCourse(
      code: 'SCH201',
      nameEn: 'Logistics & Supply Chain Management',
      nameAr: 'إدارة اللوجستيات وسلاسل الإمداد',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MTH201',
      nameEn: 'Statistics for Business',
      nameAr: 'الإحصاء للأعمال',
      credits: 3,
      category: 'College',
      department: 'College',
      isMandatory: true,
      prerequisites: ['MTH101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'HU212',
      nameEn: 'Contemporary Global Issues',
      nameAr: 'قضايا عالمية معاصرة',
      credits: 2,
      category: 'General',
      department: 'General',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 0,
    ),
    AcademicCourse(
      code: 'ACC311',
      nameEn: 'Accounting and Auditing Professional Ethics',
      nameAr: 'أخلاقيات مهنة المحاسبة والمراجعة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC312',
      nameEn: 'Accounting for Specialized Institutions',
      nameAr: 'محاسبة المؤسسات المتخصصة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC313',
      nameEn: 'Creative Accounting',
      nameAr: 'المحاسبة الإبداعية',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC411',
      nameEn: 'Selected Topics in Accounting',
      nameAr: 'موضوعات مختارة في المحاسبة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC102'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'ACC412',
      nameEn: 'Contemporary Issues in Auditing',
      nameAr: 'قضايا معاصرة في المراجعة',
      credits: 3,
      category: 'Major',
      department: 'Accounting',
      isMandatory: true,
      prerequisites: ['ACC401'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT311',
      nameEn: 'Knowledge Management',
      nameAr: 'إدارة المعرفة',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT305',
      nameEn: 'Public Administration',
      nameAr: 'الإدارة العامة',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT307',
      nameEn: 'Public Relations',
      nameAr: 'العلاقات العامة',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT312',
      nameEn: 'Entrepreneurship & Small Business',
      nameAr: 'ريادة الأعمال والمشروعات الصغيرة',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'MGT313',
      nameEn: 'Family Business Management',
      nameAr: 'إدارة الشركات العائلية',
      credits: 3,
      category: 'Major',
      department: 'Management',
      isMandatory: true,
      prerequisites: ['MGT101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'BIS303',
      nameEn: 'Information and Communication Architecture',
      nameAr: 'معمارية المعلومات والاتصالات',
      credits: 3,
      category: 'Minor',
      department: 'MIS',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'BIS304',
      nameEn: 'Enterprise Systems and Applications',
      nameAr: 'نظم وتطبيقات المؤسسة',
      credits: 3,
      category: 'Minor',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['BIS201'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'BIS305',
      nameEn: 'Introduction to E-Commerce',
      nameAr: 'مقدمة التجارة الإلكترونية',
      credits: 3,
      category: 'Minor',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['BIS201'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'BIS401',
      nameEn: 'Decision Support Systems',
      nameAr: 'نظم دعم القرار',
      credits: 3,
      category: 'Minor',
      department: 'MIS',
      isMandatory: true,
      prerequisites: ['BIS201'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'BIS405',
      nameEn: 'Information Security',
      nameAr: 'أمن المعلومات',
      credits: 3,
      category: 'Minor',
      department: 'MIS',
      isMandatory: true,
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'FIN311',
      nameEn: 'Public Finance',
      nameAr: 'المالية العامة',
      credits: 3,
      category: 'Minor',
      department: 'Finance',
      isMandatory: true,
      prerequisites: ['FIN101'],
      lectureHours: 2,
      exerciseHours: 2,
    ),
    AcademicCourse(
      code: 'PC401',
      nameEn: 'Graduation Project 1',
      nameAr: 'مشروع التخرج 1',
      credits: 1,
      category: 'Major',
      department: 'College',
      isMandatory: true,
      minEarnedCredits: 85,
      lectureHours: 0,
      exerciseHours: 0,
      labHours: 2,
    ),
    AcademicCourse(
      code: 'PC402',
      nameEn: 'Graduation Project 2',
      nameAr: 'مشروع التخرج 2',
      credits: 2,
      category: 'Major',
      department: 'College',
      isMandatory: true,
      prerequisites: ['PC401'],
      lectureHours: 0,
      exerciseHours: 0,
      labHours: 4,
    ),
    // =========================================================================
    // 6. SENIOR GRADUATION PROJECTS (مشاريع التخرج)
    // =========================================================================
    AcademicCourse(
      code: 'PRJ401',
      nameEn: 'Graduation Project (1)',
      nameAr: 'مشروع التخرج (1)',
      credits: 3,
      category: 'Major',
      department: 'College',
      isMandatory: true,
      prerequisites: ['MIS301'],
      lectureHours: 1,
      exerciseHours: 0,
      labHours: 4,
    ),
    AcademicCourse(
      code: 'PRJ402',
      nameEn: 'Graduation Project (2)',
      nameAr: 'مشروع التخرج (2)',
      credits: 3,
      category: 'Major',
      department: 'College',
      isMandatory: true,
      prerequisites: ['PRJ401'],
      lectureHours: 1,
      exerciseHours: 0,
      labHours: 4,
    ),
  ];

  /// New-regulation Detailed Study Plan (Accounting & Management).
  /// Semesters 1-4 are shared (67 credits); each major then adds 63
  /// credits in semesters 5-8, for exactly 130 credits per major.
  static const List<List<String>> sharedSemesterCodes = [
    ['MGT101', 'ACC101', 'MTH101', 'MKT101', 'ECN101', 'HU113'],
    ['MGT102', 'ACC102', 'ECN102', 'FIN101', 'HU112', 'HU211'],
    ['MGT201', 'BIS201', 'HU201', 'ECN201', 'MGT202', 'HU101', 'HU111'],
    ['BUS201', 'BUS202', 'BUS203', 'SCH201', 'MTH201', 'HU212'],
  ];

  static const List<List<String>> accountingSemesterCodes = [
    ...sharedSemesterCodes,
    ['ACC301', 'ACC302', 'ACC303', 'ACC304', 'ACC311'],
    ['ACC305', 'ACC306', 'ACC307', 'ACC312', 'ACC313'],
    ['ACC401', 'ACC402', 'FIN303', 'FIN401', 'MGT405', 'PC401'],
    ['ACC403', 'ACC404', 'ACC405', 'ACC411', 'ACC412', 'PC402'],
  ];

  /// Management core in semesters 7-8 excludes the five minor courses,
  /// which are inserted from [managementMinorSemesterCodes].
  static const List<List<String>> managementSemesterCodes = [
    ...sharedSemesterCodes,
    ['MGT301', 'MGT303', 'MGT304', 'MGT306', 'MGT311'],
    ['MGT305', 'MGT302', 'MGT307', 'MGT312', 'MGT313'],
    ['MGT401', 'MGT402', 'PC401'],
    ['MGT403', 'MGT404', 'MGT405', 'PC402'],
  ];

  /// The PDF defines exactly two Management minors. The app's legacy
  /// profile value for the BIS minor is 'MIS'.
  static const Map<String, List<List<String>>> managementMinorSemesterCodes = {
    'BIS': [
      ['BIS303', 'BIS304', 'BIS305'],
      ['BIS401', 'BIS405'],
    ],
    'MIS': [
      ['BIS303', 'BIS304', 'BIS305'],
      ['BIS401', 'BIS405'],
    ],
    'Finance': [
      ['FIN301', 'FIN302', 'FIN303'],
      ['FIN304', 'FIN311'],
    ],
  };

  /// Faculty structure: Management is the main specialisation; the
  /// following are sub-specialisations chosen within it (EELU faculty
  /// page), not independent majors. 'MIS' is the legacy profile value
  /// for MIS/BIS and 'Finance' for Finance and Investment.
  static const String mainSpecialization = 'Management';
  static const List<String> subSpecializations = [
    'Marketing',
    'Accounting',
    'Finance',
    'Supply Chain Management',
    'MIS',
  ];

  static String normalizeSubSpecialization(String? major, String? minor) {
    String? canonical(String? value) => switch (value?.trim()) {
      'BIS' || 'MIS' => 'MIS',
      'Finance' || 'Finance and Investment' => 'Finance',
      'Supply Chain' || 'Supply Chain Management' =>
        'Supply Chain Management',
      'Marketing' => 'Marketing',
      'Accounting' => 'Accounting',
      _ => null,
    };
    return canonical(minor) ?? canonical(major) ?? 'MIS';
  }

  static bool isNewRegulationMajor(String major) =>
      major == 'Accounting' || major == 'Management';

  static List<String> semesterCodes({
    required int year,
    required int semester,
    required String major,
    String? minor,
  }) {
    final override =
        AdminOverridesService.planOverrideCodes(major, year, semester);
    if (override != null) return override;
    final index = (year - 1) * 2 + (semester - 1);
    if (index < 0 || index >= 8) return const [];
    if (major == 'Accounting' ||
        (major == 'Management' &&
            normalizeSubSpecialization(major, minor) == 'Accounting')) {
      return accountingSemesterCodes[index];
    }
    if (major != 'Management') return const [];
    final core = managementSemesterCodes[index];
    if (index < 6) return core;
    final minorCodes =
        managementMinorSemesterCodes[minor]?[index - 6] ?? const <String>[];
    if (minorCodes.isEmpty) return core;
    // PDF order: major courses, Minor Courses 1-3 / 4-5, graduation project.
    return [...core.take(core.length - 1), ...minorCodes, core.last];
  }

  static AcademicCourse? courseByCode(String code, {String? major}) {
    AcademicCourse? fallback;
    for (final course in allCourses) {
      if (course.code != code) continue;
      if (major != null && course.department == major) {
        return AdminOverridesService.applyCourseOverride(course);
      }
      fallback ??= course;
      if (course.department == 'College' || course.department == 'General') {
        fallback = course;
      }
    }
    if (fallback != null) {
      return AdminOverridesService.applyCourseOverride(fallback);
    }
    for (final course in AdminOverridesService.addedCourses) {
      if (course.code == code) return course;
    }
    return null;
  }

  /// Ordered, de-duplicated courses in a new-regulation major plan.
  /// For Management without a PDF-defined minor, [includeAllManagementMinors]
  /// exposes both minor options (for planning) instead of inventing a choice.
  static List<AcademicCourse> planCourses({
    required String major,
    String? minor,
    bool includeAllManagementMinors = false,
  }) {
    final codes = <String>[];
    for (var year = 1; year <= 4; year++) {
      for (var semester = 1; semester <= 2; semester++) {
        codes.addAll(
          semesterCodes(
            year: year,
            semester: semester,
            major: major,
            minor: minor,
          ),
        );
      }
    }
    if (major == 'Management' &&
        includeAllManagementMinors &&
        (minor == null || minor == 'Management')) {
      for (final key in ['BIS', 'Finance']) {
        for (final term in managementMinorSemesterCodes[key]!) {
          codes.addAll(term);
        }
      }
    }
    final seen = <String>{};
    return [
      for (final code in codes)
        if (seen.add(code) && courseByCode(code, major: major) != null)
          courseByCode(code, major: major)!,
    ];
  }

  static int planCreditHours({required String major, String? minor}) =>
      planCourses(
        major: major,
        minor: minor,
      ).fold(0, (sum, course) => sum + course.credits);

  /// Official Study Plan mapping each Academic Year (1-4), Semester (1 or 2),
  /// and Major Department to the exact designated 5 to 6 courses prescribed by EELU bylaws.
  static List<AcademicCourse> getCoursesForSemester({
    required int year,
    required int semester,
    required String major,
    String? minor,
  }) {
    final planOverride =
        AdminOverridesService.planOverrideCodes(major, year, semester);
    if (planOverride != null) {
      return [
        for (final code in planOverride)
          if (courseByCode(code, major: major) != null)
            courseByCode(code, major: major)!,
      ];
    }
    if (isNewRegulationMajor(major)) {
      return [
        for (final code in semesterCodes(
          year: year,
          semester: semester,
          major: major,
          minor: minor,
        ))
          if (courseByCode(code, major: major) != null)
            courseByCode(code, major: major)!,
      ];
    }
    List<String> codes;

    if (year == 1 && semester == 1) {
      codes = ['HUM101', 'HUM102', 'MIS101', 'MGT101', 'ACC101', 'BUS102'];
    } else if (year == 1 && semester == 2) {
      codes = ['HUM103', 'HUM201', 'ACC102', 'ECN101', 'MKT201', 'BUS201'];
    } else if (year == 2 && semester == 1) {
      codes = ['MIS201', 'HUM202', 'ACC201', 'MGT102', 'ECN102', 'FIN201'];
    } else if (year == 2 && semester == 2) {
      codes = ['MGT201', 'MGT202', 'ACC404', 'ECN201', 'MIS301', 'BUS202'];
    } else if (year == 3 && semester == 1) {
      switch (major) {
        case 'E-Commerce':
          codes = ['ECM301', 'ECM302', 'MIS102', 'BUS401', 'ACC304'];
          break;
        case 'Management':
          codes = ['MGT301', 'MGT302', 'ECM301', 'MKT301', 'BUS401'];
          break;
        case 'Marketing':
          codes = ['MKT302', 'MKT304', 'ECM301', 'MKT307', 'BUS401'];
          break;
        case 'Accounting':
          codes = ['ACC301', 'ACC302', 'ACC303', 'ACC304', 'BUS401'];
          break;
        case 'Finance':
          codes = ['FIN301', 'FIN302', 'FIN307', 'MKT307', 'BUS401'];
          break;
        case 'MIS':
        default:
          codes = ['MIS302', 'MIS303', 'MIS304', 'BUS401', 'ECM301', 'BUS204'];
          break;
      }
    } else if (year == 3 && semester == 2) {
      switch (major) {
        case 'E-Commerce':
          codes = ['ECM303', 'ECM304', 'ECM305', 'MKT305', 'MIS103'];
          break;
        case 'Management':
          codes = ['MGT304', 'MGT303', 'FIN303', 'MIS304', 'BUS301'];
          break;
        case 'Marketing':
          codes = ['MKT303', 'MKT305', 'MKT306', 'MKT309', 'BUS301'];
          break;
        case 'Accounting':
          codes = ['ACC306', 'ACC305', 'ACC307', 'ACC309', 'BUS301'];
          break;
        case 'Finance':
          codes = ['FIN305', 'FIN306', 'FIN304', 'FIN308', 'BUS301'];
          break;
        case 'MIS':
        default:
          codes = ['MIS306', 'MIS307', 'MIS305', 'MKT402', 'MIS309'];
          break;
      }
    } else if (year == 4 && semester == 1) {
      switch (major) {
        case 'E-Commerce':
          codes = ['PRJ401', 'ECM401', 'MKT403', 'MIS104', 'BUS301', 'MGT405'];
          break;
        case 'Management':
          codes = ['PRJ401', 'MGT405', 'MGT401', 'MGT403', 'ECN301', 'MGT402'];
          break;
        case 'Marketing':
          codes = ['PRJ401', 'MKT401', 'MKT403', 'MKT308', 'MGT405', 'ECN301'];
          break;
        case 'Accounting':
          codes = ['PRJ401', 'ACC401', 'ACC405', 'ACC403', 'ACC310', 'MGT405'];
          break;
        case 'Finance':
          codes = ['PRJ401', 'FIN401', 'FIN403', 'MGT405', 'ECN301', 'BUS203'];
          break;
        case 'MIS':
        default:
          codes = ['PRJ401', 'MIS401', 'MIS402', 'MIS403', 'ECM401', 'BUS301'];
          break;
      }
    } else {
      // Year 4, Semester 2
      switch (major) {
        case 'E-Commerce':
          codes = ['PRJ402', 'MGT406', 'ECM306', 'ECN301', 'MGT404'];
          break;
        case 'Management':
          codes = ['PRJ402', 'MGT406', 'MGT404', 'MGT306', 'MKT402'];
          break;
        case 'Marketing':
          codes = ['PRJ402', 'MKT404', 'MGT406', 'MGT404', 'ACC404'];
          break;
        case 'Accounting':
          codes = ['PRJ402', 'ACC402', 'ACC406', 'MGT406', 'ECN301'];
          break;
        case 'Finance':
          codes = ['PRJ402', 'FIN402', 'FIN404', 'MGT406', 'ACC405'];
          break;
        case 'MIS':
        default:
          codes = ['PRJ402', 'MGT406', 'MGT405', 'MIS404', 'MIS308'];
          break;
      }
    }

    return [
      for (final code in codes)
        if (courseByCode(code, major: major) != null)
          courseByCode(code, major: major)!,
    ];
  }

  /// Returns all previous courses that the student was supposed to take
  /// before their current academic standing (Year & Semester).
  static List<AcademicCourse> getPreviousExpectedCourses({
    required int currentYear,
    required int currentSemester,
    required String major,
    String? minor,
  }) {
    final List<AcademicCourse> result = [];
    final Set<String> addedCodes = {};

    void addTerm(int y, int s) {
      final courses = getCoursesForSemester(
        year: y,
        semester: s,
        major: major,
        minor: minor,
      );
      for (final c in courses) {
        if (!addedCodes.contains(c.code)) {
          addedCodes.add(c.code);
          result.add(c);
        }
      }
    }

    if (currentYear == 1) {
      if (currentSemester == 2) {
        addTerm(1, 1);
      }
    } else if (currentYear == 2) {
      addTerm(1, 1);
      addTerm(1, 2);
      if (currentSemester == 2) {
        addTerm(2, 1);
      }
    } else if (currentYear == 3) {
      addTerm(1, 1);
      addTerm(1, 2);
      addTerm(2, 1);
      addTerm(2, 2);
      if (currentSemester == 2) {
        addTerm(3, 1);
      }
    } else if (currentYear >= 4) {
      addTerm(1, 1);
      addTerm(1, 2);
      addTerm(2, 1);
      addTerm(2, 2);
      addTerm(3, 1);
      addTerm(3, 2);
      if (currentSemester == 2) {
        addTerm(4, 1);
      }
    }

    return result;
  }
}
