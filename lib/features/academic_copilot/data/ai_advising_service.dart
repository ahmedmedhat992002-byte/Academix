import '../../../core/registration/registration_policy.dart';
import '../../onboarding/data/academix_courses_catalog.dart';
import '../../onboarding/data/models/academic_course.dart';
import '../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<String>? actionSuggestions;

  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.actionSuggestions,
  });
}

class AiAdvisingService {
  AiAdvisingService._();
  static final AiAdvisingService instance = AiAdvisingService._();

  /// Generates context-aware, highly intelligent academic advising responses
  ChatMessage generateResponse({
    required String query,
    required AcademicProfileState profile,
    required bool isArabic,
  }) {
    final q = query.trim().toLowerCase();
    final gpa = profile.cumulativeGpa;
    final major = profile.majorDepartment.isNotEmpty ? profile.majorDepartment : 'MIS';
    final passed = profile.passedCoursesWithGrades;
    final current = profile.currentTermCourseCodes;
    final totalCredits = profile.completedCredits;

    // 1. Inquiries about Low GPA or Academic Probation / إنذار أكاديمي
    if (q.contains('إنذار') ||
        q.contains('warning') ||
        q.contains('probation') ||
        q.contains('تعثر') ||
        q.contains('gpa بتاعي') ||
        q.contains('معدلي نازل') ||
        q.contains('ضعيف')) {
      if (gpa < 2.0) {
        final text = isArabic
            ? 'معدلك الحالي هو ($gpa)، وهذا يضعك تحت بند "الإنذار الأكاديمي" (Academic Probation).\n\n'
                '📋 خطة الإنقاذ الموصى بها:\n'
                '1. الحد الأقصى للتسجيل: طبقاً للائحة الساعات المعتمدة، لا تسجل أكثر من 12 إلى 14 ساعة معتمدة في الفصل القادم.\n'
                '2. إعادة مقررات التحسين: قم بإعادة المواد التي حصلت فيها على تقدير (D أو F) ذات الـ 3 ساعات لرفع المعدل سريعاً.\n'
                '3. تجنب المقررات الصعبة ذات المتطلبات المتشعبة هذا الترم وركز على مقررات تخصصية سهلة إلى متوسطة.\n'
                '4. احجز موعداً مع مرشدك الأكاديمي لمراجعة خطتك قبل إغلاق التسجيل.'
            : 'Your current GPA is ($gpa), placing you on Academic Probation (under 2.0).\n\n'
                '📋 Recommended Action Plan:\n'
                '1. Reduce your course load to 12-14 credits maximum.\n'
                '2. Retake any courses with grade D or F to replace points quickly.\n'
                '3. Prioritize intermediate courses rather than heavy quantitative requirements.\n'
                '4. Consult with your academic advisor before the registration deadline.';
        return ChatMessage(
          text: text,
          isUser: false,
          timestamp: DateTime.now(),
          actionSuggestions: isArabic
              ? ['إعادة مادة لتحسين المعدل', 'تحديد موعد مع المرشد', 'حساب GPA المستهدف']
              : ['Retake a course', 'Book Advisor Session', 'Target GPA Simulator'],
        );
      } else {
        final text = isArabic
            ? 'معدلك التراكمي الحالي هو ($gpa)، وهي حالة أكاديمية آمنة (Good Standing ✅).\n'
                'لرفعه فوق 3.0:\n'
                '• ركز على مقررات الـ 3 ساعات التي تميل لمجال قوتك (برمجة أو إدارة).\n'
                '• حافظ على درجات أعمال السنة والميدتيرم (40% من الدرجة الإجمالية) لضمان تفوقك في الفاينال.'
            : 'Your current GPA is ($gpa), maintaining Good Standing ✅.\n'
                'To push it above 3.0:\n'
                '• Focus on 3-credit courses aligned with your strengths.\n'
                '• Keep midterm and assignment scores above 85% to ease final exam stress.';
        return ChatMessage(
          text: text,
          isUser: false,
          timestamp: DateTime.now(),
        );
      }
    }

    // 2. Next Term Course Registration Advice / نصائح تسجيل الترم القادم
    if (q.contains('اسجل ايه') ||
        q.contains('أسجل إيه') ||
        q.contains('انصحني اسجل') ||
        q.contains('تنصحني') ||
        q.contains('ترم جاي') ||
        q.contains('next term') ||
        q.contains('register next') ||
        q.contains('recommend courses')) {
      // Find candidate courses that student hasn't passed and hasn't currently enrolled in
      final notTaken = AcademixCoursesCatalog.allCourses.where((c) {
        return !passed.containsKey(c.code) && !current.contains(c.code);
      }).toList();

      // Check prerequisites
      final eligible = notTaken.where((c) {
        if (c.prerequisites.isEmpty) return true;
        return c.prerequisites.every((prereq) => passed.containsKey(prereq));
      }).take(4).toList();

      if (eligible.isNotEmpty) {
        final buffer = StringBuffer();
        if (isArabic) {
          buffer.writeln('بناءً على لائحة تخصصك (${profile.degreeProgram.isNotEmpty ? profile.degreeProgram : major}) والمواد التي اجتزتها حتى الآن ($totalCredits ساعة معتمدة)، هذه أفضل المقررات الموصى بتسجيلها الترم القادم:');
          for (final c in eligible) {
            buffer.writeln('• ${c.code} - ${c.nameAr} (${c.credits} ساعات)');
          }
          buffer.writeln('\n💡 نصيحة التوازن: حاول الموازنة بين مقررين عملي/برمجي ومقررين نظري أو إداري لتجنب ضغط الامتحانات.');
        } else {
          buffer.writeln('Based on your major requirements ($major) and completed credits ($totalCredits hrs), here are the optimal recommended courses for next semester:');
          for (final c in eligible) {
            buffer.writeln('• ${c.code} - ${c.nameEn} (${c.credits} cr)');
          }
          buffer.writeln('\n💡 Balance Tip: Mix 2 coding/technical courses with 2 theoretical/management courses to balance midterm loads.');
        }
        return ChatMessage(
          text: buffer.toString(),
          isUser: false,
          timestamp: DateTime.now(),
          actionSuggestions: eligible.map((c) => 'متطلبات ${c.code}').toList(),
        );
      }
    }

    // 3. Graduation Requirements / متطلبات التخرج
    if (q.contains('تخرج') ||
        q.contains('graduation') ||
        q.contains('متطلبات') ||
        q.contains('باقيلي كام') ||
        q.contains('كم ساعة باقي')) {
      const requiredTotalCredits = RegistrationPolicy.graduationCreditHours;
      final remaining = (requiredTotalCredits - totalCredits).clamp(0, requiredTotalCredits);
      final estimatedTerms = (remaining / 15).ceil();

      final text = isArabic
          ? '🎓 متطلبات التخرج وتفاصيل ساعتك المعتمدة:\n\n'
              '• الساعات المطلوبة للتخرج: $requiredTotalCredits ساعة معتمدة.\n'
              '• الساعات المنجزة حتى الآن: $totalCredits ساعة.\n'
              '• الساعات المتبقية: $remaining ساعة.\n'
              '• التقدير الزمني المتوقع: حوالي $estimatedTerms فصول دراسية (Term).\n'
              '• شرط المعدل التراكمي: يجب ألا يقل GPA عند التخرج عن 2.00 كحد أدنى، ومشروع التخرج يستلزم إتمام 90 ساعة معتمدة على الأقل.'
          : '🎓 Graduation Degree Audit Summary:\n\n'
              '• Total Required Credits: $requiredTotalCredits credits.\n'
              '• Earned Credits to date: $totalCredits credits.\n'
              '• Remaining Credits: $remaining credits.\n'
              '• Projected Terms to Graduate: ~$estimatedTerms regular semesters.\n'
              '• Minimum Exit GPA: 2.00 minimum. Capstone project requires passing at least 90 credits.';
      return ChatMessage(
        text: text,
        isUser: false,
        timestamp: DateTime.now(),
        actionSuggestions: isArabic
            ? ['خطة مشروع التخرج', 'فحص الساعات المتبقية', 'توقع تاريخ التخرج']
            : ['Graduation Planner', 'Audit Remaining Hours', 'Forecast Exit Date'],
      );
    }

    // 4. Specific Course Query (e.g. CS101, MIS302, math, accounting, database)
    final matchedCourse = AcademixCoursesCatalog.allCourses.firstWhere(
      (c) => q.contains(c.code.toLowerCase()) ||
          q.contains(c.nameAr.toLowerCase()) ||
          q.contains(c.nameEn.toLowerCase()),
      orElse: () => AcademicCourse(code: '', nameEn: '', nameAr: '', credits: 0, category: ''),
    );

    if (matchedCourse.code.isNotEmpty) {
      final isPassed = passed.containsKey(matchedCourse.code);
      final isCurrent = current.contains(matchedCourse.code);
      final prereqs = matchedCourse.prerequisites;

      final buffer = StringBuffer();
      if (isArabic) {
        buffer.writeln('📖 بطاقة المقرر الأكاديمي: ${matchedCourse.code} (${matchedCourse.nameAr})');
        buffer.writeln('• عدد الساعات: ${matchedCourse.credits} ساعات معتمدة.');
        buffer.writeln('• التصنيف: ${matchedCourse.category}.');
        if (prereqs.isNotEmpty) {
          buffer.writeln('• المتطلبات السابقة: ${prereqs.join("، ")}');
        } else {
          buffer.writeln('• المتطلبات السابقة: لا يوجد متطلب سابق (مقرر مفتوح).');
        }
        if (isPassed) {
          buffer.writeln('• حالتك: ✅ تم اجتياز المقرر بنجاح بتقدير (${passed[matchedCourse.code]}).');
        } else if (isCurrent) {
          buffer.writeln('• حالتك: 🔄 مسجل لديك في جدول الفصل الحالي.');
        } else {
          final prereqsSatisfied = prereqs.every((p) => passed.containsKey(p));
          buffer.writeln(prereqsSatisfied
              ? '• الأهلية للتسجيل: ✅ مستوفٍ لكافة المتطلبات السابقة ومتاح للتسجيل.'
              : '• الأهلية للتسجيل: ⚠️ يتطلب منك اجتياز: ${prereqs.where((p) => !passed.containsKey(p)).join(", ")} أولاً.');
        }
      } else {
        buffer.writeln('📖 Course Syllabus Factsheet: ${matchedCourse.code} (${matchedCourse.nameEn})');
        buffer.writeln('• Credit Hours: ${matchedCourse.credits} hrs.');
        buffer.writeln('• Category: ${matchedCourse.category}.');
        buffer.writeln('• Prerequisites: ${prereqs.isEmpty ? "None" : prereqs.join(", ")}.');
        if (isPassed) {
          buffer.writeln('• Status: ✅ Passed with grade (${passed[matchedCourse.code]}).');
        } else if (isCurrent) {
          buffer.writeln('• Status: 🔄 Currently enrolled in your term schedule.');
        }
      }
      return ChatMessage(
        text: buffer.toString(),
        isUser: false,
        timestamp: DateTime.now(),
      );
    }

    // 5. General intelligent response tailored to the student profile
    final generalResponse = isArabic
        ? 'أهلاً بك يا ${profile.studentName.isNotEmpty ? profile.studentName : "زميلي"}! بصفتي مرشدك الأكاديمي الذكي (AI Advising Chatbot)، أنا مطلع على ملفك في قسم $major بمعدل تراكمي ($gpa) وساعات مجتازة ($totalCredits ساعة).\n\n'
            'يمكنك سؤالي عن:\n'
            '1. "تنصحني أسجل إيه الترم القادم؟"\n'
            '2. "إزاي أرفع الـ GPA وأتجنب الإنذارات الأكاديمية؟"\n'
            '3. "هل مادة معينة مسموح لي بتسجيلها وما متطلباتها؟"\n'
            '4. "فاضل لي كام ساعة للتخرج؟"\n\n'
            'بماذا تحب أن نبدأ اليوم؟'
        : 'Welcome ${profile.studentName.isNotEmpty ? profile.studentName : "Student"}! As your AI Academic Advisor, I have reviewed your profile ($major major, GPA: $gpa, completed credits: $totalCredits hrs).\n\n'
            'You can ask me:\n'
            '1. "What courses should I register next term?"\n'
            '2. "How to raise my GPA above 3.0?"\n'
            '3. "Check prerequisites for any course code (e.g. CS301, MIS302)."\n'
            '4. "How many hours remain until graduation?"\n\n'
            'How can I help with your academic plan today?';

    return ChatMessage(
      text: generalResponse,
      isUser: false,
      timestamp: DateTime.now(),
      actionSuggestions: isArabic
          ? ['نصائح تسجيل الترم القادم', 'متطلبات التخرج', 'كيف أرفع الـ GPA']
          : ['Next term courses', 'Graduation audit', 'How to raise GPA'],
    );
  }
}
