import '../../../core/admin/admin_overrides_service.dart';
import '../../../core/registration/registration_policy.dart';
import '../../onboarding/data/academix_courses_catalog.dart';
import '../../onboarding/data/models/academic_course.dart';
import '../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../timetable/data/official_exam_schedule.dart';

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

/// On-device academic advising chatbot.
///
/// No network, no API key and no cost: intent scoring over normalized
/// Egyptian Arabic / Modern Standard Arabic / English text, with synonym
/// and typo tolerance, answered from the student's real profile, the
/// course catalog, the registration policy and the official exam
/// schedule. Anything outside that scope still gets a useful reply that
/// steers back to studying instead of a dead-end "I don't understand".
class AiAdvisingService {
  AiAdvisingService._();
  static final AiAdvisingService instance = AiAdvisingService._();

  ChatMessage generateResponse({
    required String query,
    required AcademicProfileState profile,
    required bool isArabic,
    List<ChatMessage> history = const [],
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final raw = query.trim();
    final ar = _replyInArabic(raw, isArabic);
    final ctx = _Ctx(profile, ar, clock);

    if (raw.isEmpty) return _msg(_welcome(ctx), ctx, _mainChips(ctx));

    final q = _normalize(raw);

    // Simple arithmetic, e.g. "130-67" or "كام 15 في 4".
    final math = _tryMath(raw, q, ctx);
    if (math != null) return math;

    // A specific course mentioned by code or (fuzzy) name wins over
    // generic intents, unless the user clearly asks about exams.
    final course = _matchCourse(q);
    final intent = _detectIntent(q);

    final courseFocused = intent == _Intent.unknown ||
        q.contains('متطلب') ||
        q.contains('ماده') ||
        q.contains('اسجلها') ||
        q.contains('ينفع') ||
        _hasCourseCode(q);
    if (course != null && courseFocused) {
      return _courseAnswer(ctx, course, q);
    }

    switch (intent) {
      case _Intent.greeting:
        return _msg(_pick(ctx, [
          'أهلاً ${ctx.firstName} 👋 عامل إيه؟ أنا مساعدك في Academix، اسألني عن موادك وامتحاناتك وتسجيلك وهجاوبك من بياناتك الحقيقية.',
          'يا أهلاً ${ctx.firstName} 👋 نورتني. تحب نبدأ بإيه: امتحاناتك، موادك، ولا حالة تسجيلك؟',
          'أهلاً بيك ${ctx.firstName} 👋 أنا جاهز، اسألني أي حاجة عن دراستك.',
        ], [
          'Hi ${ctx.firstName} 👋 How can I help with your studies today?',
          'Hello ${ctx.firstName} 👋 Ask me about your courses, exams or registration.',
        ]), ctx, _mainChips(ctx));
      case _Intent.howAreYou:
        return _msg(_pick(ctx, [
          'تمام الحمد لله، شغال ومركز معاك 😄 إنت عامل إيه في المذاكرة؟ لو محتاج ترتيب لموادك أو امتحاناتك أنا جاهز.',
          'بخير يا ${ctx.firstName}، تسلم على السؤال. خلينا نشوف دراستك: تحب تعرف أقرب امتحان ولا حالة تسجيلك؟',
        ], [
          "I'm doing great, thanks for asking 😄 How is your studying going?",
        ]), ctx, _mainChips(ctx));
      case _Intent.thanks:
        return _msg(_pick(ctx, [
          'العفو يا ${ctx.firstName} 🙏 أي وقت تحتاجني أنا موجود. بالتوفيق في امتحاناتك!',
          'تحت أمرك دايماً 💪 لو جت في بالك أي حاجة تانية عن موادك أو تسجيلك اسألني.',
        ], [
          "You're welcome 🙏 Good luck with your exams!",
        ]), ctx, _mainChips(ctx));
      case _Intent.bye:
        return _msg(_pick(ctx, [
          'مع السلامة يا ${ctx.firstName} 👋 ذاكر كويس، وأنا هنا وقت ما تحتاجني.',
          'سلام يا بطل 👋 ربنا يوفقك، وارجعلي في أي وقت.',
        ], [
          'Goodbye ${ctx.firstName} 👋 Come back anytime.',
        ]), ctx, const []);
      case _Intent.whoAreYou:
        return _msg(ar
            ? 'أنا مساعدك الأكاديمي جوه Academix 🤖 بشتغل على جهازك من غير إنترنت، وبجاوب من بياناتك الحقيقية: موادك المسجلة، ساعاتك من 130، جدول امتحاناتك، وحالة تسجيلك وقرار المرشد. أنا مساعد استشاري مش جهة رسمية، والقرارات الرسمية عند الـAdmin والـAdviser.'
            : "I'm your academic assistant inside Academix 🤖 I run on your device, offline, and answer from your real data: registered courses, credits out of 130, your exam schedule and registration status. I'm advisory only, not an official authority.",
            ctx, _mainChips(ctx));
      case _Intent.help:
        return _msg(ar
            ? 'أقدر أساعدك في حاجات كتير، جرّب تسألني:\n• «موادي إيه الترم ده؟»\n• «أقرب امتحان إمتى؟» و«جدول امتحاناتي كله»\n• «باقيلي كام ساعة على التخرج؟»\n• «حالة تسجيلي إيه؟» و«المرشد وافق ولا لسه؟»\n• «أسجل إيه الترم الجاي؟»\n• أي مادة بالاسم أو الكود، زي «MGT101» أو «مبادئ الإدارة»\n• «إزاي أرفع الـGPA؟» و«نصايح مذاكرة»\nوكلمني بالمصري أو الفصحى أو الإنجليزي، براحتك.'
            : 'Try asking me:\n• "What are my courses this term?"\n• "When is my nearest exam?"\n• "How many credits remain to graduate?"\n• "What is my registration status?"\n• "What should I register next term?"\n• Any course by name or code, e.g. MGT101',
            ctx, _mainChips(ctx));
      case _Intent.joke:
        return _msg(_pick(ctx, [
          'طالب سأل المرشد: «أقدر أسجل 21 ساعة؟» قاله: «تقدر… بس الامتحانات هتسجلك هي كمان» 😄 يلا، نرجع للجد: تحب تشوف امتحاناتك؟',
          'ليه الطالب بيحب جدول الامتحانات؟ عشان بيحس إن الوقت بيجري أسرع منه 😅 طب قولي، أقرب امتحان عندك عارف معاده؟',
        ], [
          'Why did the student bring a ladder to the exam? To reach the high grades 😄 Now, shall we check your nearest exam?',
        ]), ctx, _mainChips(ctx));
      case _Intent.motivation:
        return _msg(ar
            ? 'حاسس بيك يا ${ctx.firstName} 💪 الضغط طبيعي قبل الامتحانات، بس إنت قطعت ${ctx.done} ساعة من 130، يعني ماشي في الطريق فعلاً. خدها مادة مادة: راجع أقرب امتحان الأول، وذاكر في جلسات قصيرة 25 دقيقة وراحة 5. تحب أرتبلك امتحاناتك بالأقرب عشان تبدأ بالأهم؟'
            : 'I hear you, ${ctx.firstName} 💪 You have already completed ${ctx.done} of 130 credits. Take it one course at a time, starting with the nearest exam. Want me to order your exams by date?',
            ctx, _examChips(ctx));
      case _Intent.studyTips:
        return _msg(ar
            ? 'نصايح مذاكرة عملية:\n• ابدأ بالمادة الأقرب امتحاناً، مش الأسهل.\n• ذاكر بجلسات 25 دقيقة تركيز و5 راحة، والموبايل بعيد.\n• حل أسئلة وامتحانات سابقة بدل القراءة بس.\n• لخّص كل محاضرة في صفحة واحدة بكلامك.\n• راجع الملخصات قبل النوم، الذاكرة بتثبت أثناء النوم.\nتحب أقولك ترتيب امتحاناتك عشان تخطط على أساسه؟'
            : 'Study tips: start with the nearest exam, use 25-minute focus sessions, solve past papers, summarise each lecture on one page, and revise before sleep.',
            ctx, _examChips(ctx));
      case _Intent.summary:
        return _msg(_summary(ctx), ctx, _mainChips(ctx));
      case _Intent.myCourses:
        return _msg(_myCourses(ctx), ctx, _examChips(ctx));
      case _Intent.passedCourses:
        return _msg(_passedCourses(ctx), ctx, _mainChips(ctx));
      case _Intent.failedCourses:
        return _msg(_failedCourses(ctx), ctx, _mainChips(ctx));
      case _Intent.gpaValue:
        return _msg(_gpaValue(ctx), ctx, _gpaChips(ctx));
      case _Intent.gpaImprove:
        return _msg(_gpaImprove(ctx), ctx, _gpaChips(ctx));
      case _Intent.probation:
        return _msg(_probation(ctx), ctx, _gpaChips(ctx));
      case _Intent.credits:
        return _msg(_credits(ctx), ctx, _mainChips(ctx));
      case _Intent.graduation:
        return _msg(_graduation(ctx), ctx, _mainChips(ctx));
      case _Intent.capstone:
        return _msg(_capstone(ctx), ctx, _mainChips(ctx));
      case _Intent.nextTerm:
        return _msg(_nextTerm(ctx), ctx, _mainChips(ctx));
      case _Intent.exams:
        return _msg(_exams(ctx, nearestOnly: false), ctx, _examChips(ctx));
      case _Intent.nearestExam:
        return _msg(_exams(ctx, nearestOnly: true), ctx, _examChips(ctx));
      case _Intent.registrationStatus:
        return _msg(_registrationStatus(ctx), ctx, _mainChips(ctx));
      case _Intent.registrationRules:
        return _msg(_registrationRules(ctx), ctx, _mainChips(ctx));
      case _Intent.roles:
        return _msg(_roles(ctx), ctx, _mainChips(ctx));
      case _Intent.specializations:
        return _msg(_specializations(ctx), ctx, _mainChips(ctx));
      case _Intent.creditLimits:
        return _msg(ar
            ? 'حدود التسجيل في اللائحة:\n• الفصل العادي: من 6 لحد 19 ساعة.\n• فصل التخرج: لحد 21 ساعة.\n• الصيفي: لحد 9 ساعات، و11 لو فصل تخرج.\nإنت مسجل الترم ده ${ctx.profile.currentTermCredits} ساعة في ${ctx.current.length} مادة.'
            : 'Registration limits: regular term 6-19 credits, graduation term up to 21, summer up to 9 (11 for graduation). You currently have ${ctx.profile.currentTermCredits} credits.',
            ctx, _mainChips(ctx));
      case _Intent.myInfo:
        return _msg(_myInfo(ctx), ctx, _mainChips(ctx));
      case _Intent.appHelp:
        return _msg(ar
            ? 'Academix بيجمع خطتك كلها في مكان واحد: خطة الـ130 ساعة وتقدمك، تسجيل المواد وقواعد الأدوار، جدول الامتحانات وامتحاناتك مميزة بنجمة، ومتابعة الحضور والالتماسات والإشعارات. اسألني عن أي جزء وأنا أشرحهولك، أو اسألني عن بياناتك إنت على طول.'
            : 'Academix brings your 130-credit plan, course registration, exam schedule and follow-up into one place. Ask me about any part, or about your own data directly.',
            ctx, _mainChips(ctx));
      case _Intent.today:
        return _msg(ar
            ? 'النهاردة ${ctx.clock.day}/${ctx.clock.month}/${ctx.clock.year}. ${_nearestExamLine(ctx)}'
            : 'Today is ${ctx.clock.day}/${ctx.clock.month}/${ctx.clock.year}. ${_nearestExamLine(ctx)}',
            ctx, _examChips(ctx));
      case _Intent.followUp:
        return _followUp(ctx, q, history);
      case _Intent.unknown:
        return _msg(_outOfScope(ctx, raw), ctx, _mainChips(ctx));
    }
  }

  // ---------------------------------------------------------------- data

  String _welcome(_Ctx ctx) => ctx.ar
      ? 'أهلاً ${ctx.firstName} 👋 أنا مساعدك الأكاديمي في Academix. إنت مخلص ${ctx.done} من 130 ساعة${ctx.current.isEmpty ? '' : ' ومسجل ${ctx.current.length} مادة الترم ده'}. اسألني عن امتحاناتك، موادك، حالة تسجيلك، أو أي كلام يخطر على بالك.'
      : 'Hi ${ctx.firstName} 👋 I am your Academix academic assistant. You have completed ${ctx.done} of 130 credits. Ask me about your exams, courses or registration status.';

  String _summary(_Ctx ctx) {
    final p = ctx.profile;
    final pendingCount = p.pendingTermCourseCodes.length;
    if (!ctx.ar) {
      final pendingNote = pendingCount > 0 ? ' ($pendingCount pending advisor approval)' : '';
      return 'Your snapshot: ${ctx.done}/130 credits done, ${ctx.remaining} remaining, GPA ${ctx.gpaText}, ${ctx.current.length} approved courses this term (${p.approvedTermCredits} credits)$pendingNote. Registration: ${_statusText(ctx)}. ${_nearestExamLine(ctx)}';
    }
    final pendingNote = pendingCount > 0 ? ' (+ $pendingCount قيد موافقة المرشد)' : '';
    return 'ملخصك يا ${ctx.firstName} 📊\n• الساعات: مخلص ${ctx.done} من 130، وباقيلك ${ctx.remaining}.\n• المعدل التراكمي: ${ctx.gpaText}.\n• الترم ده: ${ctx.current.length} مادة معتمدة بـ${p.approvedTermCredits} ساعة$pendingNote.\n• حالة التسجيل: ${_statusText(ctx)}.\n• ${_nearestExamLine(ctx)}';
  }

  String _myCourses(_Ctx ctx) {
    final p = ctx.profile;
    final pending = p.pendingTermCourseCodes.toList()..sort();
    if (ctx.current.isEmpty) {
      if (pending.isNotEmpty) {
        return ctx.ar
            ? 'عندك ${pending.length} مواد (${pending.join('، ')}) قيد موافقة المرشد الأكاديمي ⏳ ولسه مش محتسبة كمسجلة رسمياً لحد ما يوافق عليها.'
            : 'You have ${pending.length} courses (${pending.join(', ')}) pending advisor approval and not yet counted as enrolled.';
      }
      return ctx.ar
          ? 'مش ظاهر عندي مواد معتمدة ليك الترم ده. ${p.isFirstYear ? 'في الفرقة الأولى المرشد الأكاديمي هو اللي بيسجللك المواد.' : 'لو سجلت ولسه مستني موافقة المرشد، هتظهر بعد الاعتماد.'} تحب تعرف حالة تسجيلك؟'
          : 'I do not see any approved courses for you this term yet. Want to check your registration status?';
    }
    final lines = ctx.current
        .map((c) => '• ${c.code} - ${ctx.ar ? c.nameAr : c.nameEn} (${c.credits} ${ctx.ar ? 'ساعات' : 'cr'})')
        .join('\n');
    final pendingLine = pending.isEmpty
        ? ''
        : (ctx.ar
            ? '\n\n⏳ مواد قيد موافقة المرشد (غير معتمدة بعد): ${pending.join('، ')}'
            : '\n\n⏳ Pending advisor approval: ${pending.join(', ')}');
    return ctx.ar
        ? 'موادك المعتمدة الترم ده (${ctx.current.length} مادة، ${p.approvedTermCredits} ساعة):\n$lines$pendingLine\n\nتحب تعرف مواعيد امتحاناتهم؟'
        : 'Your approved courses this term (${ctx.current.length} courses, ${p.approvedTermCredits} credits):\n$lines$pendingLine';
  }

  String _passedCourses(_Ctx ctx) {
    final passed = ctx.profile.passedCoursesWithGrades.entries
        .where((e) => e.value != 'F')
        .toList();
    if (passed.isEmpty) {
      return ctx.ar
          ? 'لسه مفيش مواد مجتازة مسجلة في ملفك. أول ما تظهر نتايجك هتلاقيها هنا، وساعاتك المنجزة حالياً ${ctx.done} من 130.'
          : 'No passed courses are recorded in your profile yet.';
    }
    final lines = passed.map((e) {
      final c = _courseByCode(e.key);
      final name = c == null ? e.key : (ctx.ar ? c.nameAr : c.nameEn);
      return '• ${e.key} - $name: ${e.value}';
    }).join('\n');
    return ctx.ar
        ? 'المواد اللي اجتزتها (${passed.length} مادة، ${ctx.done} ساعة):\n$lines'
        : 'Courses you passed (${passed.length}, ${ctx.done} credits):\n$lines';
  }

  String _failedCourses(_Ctx ctx) {
    final failed = ctx.profile.passedCoursesWithGrades.entries
        .where((e) => e.value == 'F')
        .toList();
    final unpassed = ctx.profile.getFailedOrUnpassedCourses();
    if (failed.isEmpty && unpassed.isEmpty) {
      return ctx.ar
          ? 'مفيش مواد راسبة أو متأخرة ظاهرة في ملفك، كمل كده 👏'
          : 'No failed or overdue courses show in your profile. Keep it up 👏';
    }
    final b = StringBuffer(ctx.ar
        ? 'المواد اللي محتاجة انتباه:\n'
        : 'Courses that need attention:\n');
    for (final e in failed) {
      final c = _courseByCode(e.key);
      b.writeln('• ${e.key} - ${c == null ? e.key : (ctx.ar ? c.nameAr : c.nameEn)}: F ${ctx.ar ? '(محتاجة إعادة)' : '(retake needed)'}');
    }
    for (final c in unpassed.where((c) => !failed.any((e) => e.key == c.code))) {
      b.writeln('• ${c.code} - ${ctx.ar ? c.nameAr : c.nameEn} ${ctx.ar ? '(لسه ما اجتزتهاش)' : '(not passed yet)'}');
    }
    b.write(ctx.ar
        ? 'إعادة مادة الـF بترفع معدلك أسرع من أي حاجة، فخليها أولوية في التسجيل الجاي.'
        : 'Retaking an F lifts your GPA faster than anything else.');
    return b.toString();
  }

  String _gpaValue(_Ctx ctx) {
    if (ctx.profile.passedCoursesWithGrades.isEmpty) {
      return ctx.ar
          ? 'لسه مفيش درجات مسجلة في ملفك، فالمعدل التراكمي مش محسوب لحد دلوقتي. هيظهر أول ما نتايجك تتسجل.'
          : 'No grades are recorded yet, so your GPA is not calculated so far.';
    }
    final standing = ctx.gpa >= 3.5
        ? (ctx.ar ? 'ممتاز، كمل على كده 🌟' : 'excellent 🌟')
        : ctx.gpa >= 3.0
            ? (ctx.ar ? 'جيد جداً وقريب من الامتياز' : 'very good')
            : ctx.gpa >= 2.0
                ? (ctx.ar ? 'في المنطقة الآمنة' : 'in the safe zone')
                : (ctx.ar ? 'تحت 2.0، وده نطاق الإنذار الأكاديمي' : 'below 2.0, the probation range');
    return ctx.ar
        ? 'معدلك التراكمي الحالي ${ctx.gpaText}، يعني $standing. مخلص ${ctx.done} ساعة من 130. تحب خطة عملية لرفعه؟'
        : 'Your cumulative GPA is ${ctx.gpaText} ($standing), with ${ctx.done} of 130 credits done.';
  }

  String _gpaImprove(_Ctx ctx) => ctx.ar
      ? 'خطة عملية لرفع المعدل من ${ctx.gpaText}:\n• أعد أي مادة جبت فيها D أو F، دي أسرع طريقة لأن الدرجة الجديدة بتحل محل القديمة في الحساب.\n• ما تزودش الحمل عن طاقتك: 15-18 ساعة بتركيز أحسن من 19 بتشتت.\n• اختار مواد الترم الجاي بتوازن بين النظري والعملي.\n• اهتم بأعمال السنة والميدتيرم من أول الترم، مش قبل الفاينال.\nتحب أرشحلك مواد الترم الجاي على أساس اللي خلصته؟'
      : 'To raise your GPA from ${ctx.gpaText}: retake D/F courses first, keep a focused 15-18 credit load, balance theory and practical courses, and protect your midterm and coursework marks from day one.';

  String _probation(_Ctx ctx) {
    if (ctx.profile.passedCoursesWithGrades.isEmpty) {
      return ctx.ar
          ? 'لسه مفيش درجات مسجلة، فمفيش إنذار ولا حاجة. الإنذار الأكاديمي بيبدأ لما المعدل التراكمي ينزل تحت 2.0.'
          : 'No grades recorded yet, so no warning. Probation starts when GPA falls below 2.0.';
    }
    if (ctx.gpa < 2.0) {
      return ctx.ar
          ? 'معدلك ${ctx.gpaText}، وده تحت 2.0 يعني في نطاق الإنذار الأكاديمي ⚠️ خطة الخروج: سجل حمل أخف الترم الجاي، أعد مواد الـD والـF، وراجع خطتك مع مرشدك قبل قفل التسجيل. القرار الرسمي عند الإدارة والمرشد، وأنا بساعدك ترتب الخطة.'
          : 'Your GPA is ${ctx.gpaText}, below 2.0, which is the probation range ⚠️ Take a lighter load, retake D/F courses, and review your plan with your advisor.';
    }
    return ctx.ar
        ? 'لا، مفيش عليك إنذار ✅ معدلك ${ctx.gpaText} وفوق حد الإنذار (2.0). حافظ عليه فوق 2.5 عشان تبقى مرتاح.'
        : 'No warning on you ✅ Your GPA is ${ctx.gpaText}, above the 2.0 probation line.';
  }

  String _credits(_Ctx ctx) => ctx.ar
      ? 'إنت مخلص ${ctx.done} ساعة من 130، وباقيلك ${ctx.remaining} ساعة. ${ctx.remaining == 0 ? 'يعني كملت متطلب الساعات 🎓' : 'لو مشيت بمعدل 15-18 ساعة في الترم، فاضلك حوالي ${(ctx.remaining / 16).ceil()} ترم تقريباً.'} ومعتمد ليك الترم ده ${ctx.profile.approvedTermCredits} ساعة.'
      : 'You completed ${ctx.done} of 130 credits, with ${ctx.remaining} remaining. This term you have ${ctx.profile.approvedTermCredits} approved credits.';

  String _graduation(_Ctx ctx) => ctx.ar
      ? '🎓 التخرج محتاج 130 ساعة معتمدة ومعدل تراكمي لا يقل عن 2.0. إنت مخلص ${ctx.done} وباقيلك ${ctx.remaining} ساعة، ومعدلك ${ctx.gpaText}. مشروع التخرج بيبدأ بعد إتمام 85 ساعة، وإنت ${ctx.done >= 85 ? 'عديت الشرط ده ✅' : 'لسه محتاج ${85 - ctx.done} ساعة عشان توصله'}. أول 4 فصول مشتركة 67 ساعة، والتخصص الفرعي من الفصل الخامس.'
      : '🎓 Graduation needs 130 credits and a GPA of at least 2.0. You have ${ctx.done} done and ${ctx.remaining} remaining, GPA ${ctx.gpaText}. The graduation project starts after 85 credits.';

  String _capstone(_Ctx ctx) => ctx.ar
      ? 'مشروع التخرج بيبدأ بعد ما تتم 85 ساعة معتمدة. إنت مخلص ${ctx.done} ساعة، يعني ${ctx.done >= 85 ? 'تقدر تبدأ فيه ✅ كلم مرشدك عن اختيار الموضوع والمشرف.' : 'لسه محتاج ${85 - ctx.done} ساعة وتوصله، ركز تخلص موادك الحالية الأول.'}'
      : 'The graduation project starts after 85 completed credits. You have ${ctx.done}, so ${ctx.done >= 85 ? 'you can start ✅' : 'you need ${85 - ctx.done} more credits'}.';

  String _nextTerm(_Ctx ctx) {
    var eligible = ctx.profile.eligibleTermCourses
        .where((c) => !ctx.profile.currentTermCourseCodes.contains(c.code))
        .toList();
    if (eligible.isEmpty) {
      eligible = AcademixCoursesCatalog.allCourses
          .where((c) =>
              !ctx.profile.hasPassed(c.code) &&
              !ctx.profile.currentTermCourseCodes.contains(c.code) &&
              ctx.profile.meetsPrerequisites(c))
          .toList();
    }
    if (eligible.isEmpty) {
      return ctx.ar
          ? 'مش لاقي مواد متاحة للتسجيل على أساس اللي خلصته (${ctx.done} ساعة). ممكن تكون خلصت أغلب خطتك أو مستني نتايج مواد حالية تفتح متطلبات جديدة. راجع مرشدك قبل التسجيل عشان تتأكد.'
          : 'I cannot find eligible courses based on your record yet. Check with your advisor before registration.';
    }
    final picks = eligible.take(6).toList();
    final lines = picks
        .map((c) => '• ${c.code} - ${ctx.ar ? c.nameAr : c.nameEn} (${c.credits} ${ctx.ar ? 'ساعات' : 'cr'})')
        .join('\n');
    final total = picks.fold<int>(0, (s, c) => s + c.credits);
    return ctx.ar
        ? 'على أساس اللي خلصته (${ctx.done} ساعة) ومتطلبات كل مادة، دي مواد تقدر تسجلها الترم الجاي:\n$lines\n\nالمجموع $total ساعة، وده جوه حد التسجيل (لحد 19). وازن بين النظري والعملي، والقرار النهائي بعد موافقة مرشدك.'
        : 'Based on your completed ${ctx.done} credits and prerequisites, you can register:\n$lines\n\nTotal $total credits, within the 19-credit limit.';
  }

  String _exams(_Ctx ctx, {required bool nearestOnly}) {
    final mine = ctx.myExams;
    if (ctx.current.isEmpty) {
      return ctx.ar
          ? 'مش ظاهر عندي مواد مسجلة ليك، فمش قادر أحدد امتحاناتك. جدول امتحانات ${OfficialExamSchedule.termLabelAr} من 2 لـ21 يناير 2027، فترتين: 9-11 صباحاً و2-4 عصراً. سجل موادك أو اتأكد إنها ظاهرة في حسابك وأنا أطلعلك مواعيدها على طول.'
          : 'No registered courses show for you, so I cannot pick your exams. Finals run 2-21 Jan 2027, 09:00-11:00 and 14:00-16:00.';
    }
    if (mine.isEmpty) {
      return ctx.ar
          ? 'موادك المسجلة (${ctx.current.map((c) => c.code).join('، ')}) مش لاقي ليها مواعيد في جدول امتحانات ${OfficialExamSchedule.termLabelAr} المنشور في التطبيق. ممكن الجدول يتحدث من الإدارة، فراجع قسم الامتحانات في التطبيق أو كلم الإدارة للتأكيد.'
          : 'Your registered courses do not appear in the published finals schedule in the app yet. Check the exams section or the administration for updates.';
    }
    final upcoming = mine.where((e) => !ctx.clock.isAfter(_examEnd(e))).toList();
    if (nearestOnly) {
      if (upcoming.isEmpty) {
        return ctx.ar
            ? 'كل امتحانات موادك المسجلة في الجدول الحالي عدت خلاص ✅ آخرها كان ${_examLine(ctx, mine.last)}.'
            : 'All your scheduled exams have passed ✅';
      }
      final e = upcoming.first;
      return ctx.ar
          ? 'أقرب امتحان ليك ⭐ ${_examLine(ctx, e)}، يعني باقي ${_daysText(ctx, e)}. ركز عليه الأول، وبعده ${upcoming.length > 1 ? _examLine(ctx, upcoming[1]) : 'مفيش امتحانات تانية في جدولك'}.'
          : 'Your nearest exam ⭐ ${_examLine(ctx, e)}, in ${_daysText(ctx, e)}.';
    }
    final lines = mine.map((e) => '⭐ ${_examLine(ctx, e)}').join('\n');
    return ctx.ar
        ? 'جدول امتحاناتك (${OfficialExamSchedule.termLabelAr}):\n$lines\n\nدول امتحانات موادك المسجلة بس، مميزة بنجمة زي ما هتلاقيها في قسم الامتحانات.'
        : 'Your exam schedule (${OfficialExamSchedule.termLabelEn}):\n$lines';
  }

  String _nearestExamLine(_Ctx ctx) {
    final upcoming =
        ctx.myExams.where((e) => !ctx.clock.isAfter(_examEnd(e))).toList();
    if (upcoming.isEmpty) {
      return ctx.ar
          ? 'مفيش امتحان قادم ظاهر لموادك المسجلة في الجدول الحالي.'
          : 'No upcoming exam shows for your registered courses.';
    }
    final e = upcoming.first;
    return ctx.ar
        ? 'أقرب امتحان: ${_examLine(ctx, e)}، باقي ${_daysText(ctx, e)}.'
        : 'Nearest exam: ${_examLine(ctx, e)}, in ${_daysText(ctx, e)}.';
  }

  String _statusText(_Ctx ctx) {
    final s = ctx.profile.registrationStatus;
    if (!ctx.ar) {
      return switch (s) {
        RegistrationStatus.draft => 'draft, not submitted yet',
        RegistrationStatus.pendingAdviser => 'pending adviser approval',
        RegistrationStatus.revisionRequested => 'revision requested by adviser',
        RegistrationStatus.rejected => 'rejected by adviser',
        RegistrationStatus.approved => 'approved and enrolled',
        RegistrationStatus.adminRegistered => 'registered by Admin and locked',
      };
    }
    return switch (s) {
      RegistrationStatus.draft => 'مسودة، لسه ما اتبعتتش للمرشد',
      RegistrationStatus.pendingAdviser => 'قيد موافقة الادفيزور ⏳',
      RegistrationStatus.revisionRequested => 'المرشد طلب تعديل',
      RegistrationStatus.rejected => 'مرفوض من المرشد ❌',
      RegistrationStatus.approved => 'معتمدة ومفعّلة ✅',
      RegistrationStatus.adminRegistered => 'مسجلة من الـAdmin ومقفولة ✅',
    };
  }

  String _registrationStatus(_Ctx ctx) {
    final p = ctx.profile;
    final pendingCount = p.pendingTermCourseCodes.length;
    final base = ctx.ar
        ? 'حالة تسجيلك: ${_statusText(ctx)}. معتمد ${ctx.current.length} مادة بـ${p.approvedTermCredits} ساعة${pendingCount > 0 ? '، و$pendingCount مادة قيد الموافقة' : ''}.'
        : 'Your registration is ${_statusText(ctx)}, with ${ctx.current.length} approved courses (${p.approvedTermCredits} credits)${pendingCount > 0 ? ' and $pendingCount pending approval' : ''}.';
    final next = switch (p.registrationStatus) {
      RegistrationStatus.draft => ctx.ar
          ? p.isFirstYear
              ? 'في سنة أولى المرشد الأكاديمي (Adviser) هو اللي بيسجللك المواد ويعتمدها فوراً.'
              : 'راجع موادك وابعتها للمرشد عشان يوافق عليها قبل ما تتسجل رسمياً.'
          : '',
      RegistrationStatus.pendingAdviser => ctx.ar
          ? 'طلبك قيد موافقة الادفيزور دلوقتي؛ المواد مش بتتحسب مسجلة لحد ما يوافق عليها، وتقدر تعدّلها أو تلغيها قبل قراره.'
          : 'Your request is awaiting advisor approval; courses are not enrolled until approved, and you may edit or cancel before a decision.',
      RegistrationStatus.revisionRequested || RegistrationStatus.rejected => ctx.ar
          ? 'التسجيل مفتوح ليك للتعديل وإعادة الإرسال للمرشد.'
          : 'You can edit and resubmit your courses to the advisor.',
      RegistrationStatus.approved ||
      RegistrationStatus.adminRegistered =>
        ctx.ar
            ? 'تسجيلك معتمد ومفعّل.'
            : 'Your registration is approved and active.',
    };
    return '$base $next'.trim();
  }

  String _registrationRules(_Ctx ctx) => ctx.ar
      ? 'قواعد التسجيل ببساطة:\n• سنة أولى بس: المرشد الأكاديمي (Adviser) بيسجل موادك وبتتعتمد فوراً.\n• من سنة تانية للتخرج: إنت بتسجل بنفسك والتسجيل بيبقى قيد موافقة الادفيزور ومش بيتحسب مسجل إلا بعد ما يوافق.\n• الحمل العادي من 6 لـ19 ساعة، وفصل التخرج لحد 21.\nحالتك إنت: ${_statusText(ctx)}.'
      : 'Registration rules: In first year only, the Advisor registers your courses and they are approved immediately. From year two to graduation, you self-register and courses remain pending advisor approval until approved. Your status: ${_statusText(ctx)}.';

  String _roles(_Ctx ctx) => ctx.ar
      ? 'الأدوار في Academix:\n🎓 الطالب: من سنة تانية يسجل مواده وتكون قيد موافقة المرشد، ويتابع خطته وامتحاناته.\n🧭 الـAdviser: يسجل مواد سنة أولى (وتُعتمد فوراً)، ويوافق أو يرفض تسجيل طلاب سنة تانية فأعلى مع إمكانية كتابة سبب.\n🛡️ الـAdmin: يدير الخطط وجداول الامتحانات ويستورد الحضور والجداول من Excel.'
      : 'Roles: students self-register from year two (pending advisor approval); Advisers register first-year students directly and approve/reject year-2+ registrations; Admin manages plans, exams, and imports.';

  String _specializations(_Ctx ctx) => ctx.ar
      ? 'التخصص الرئيسي Management، وجواه 5 تخصصات فرعية: Marketing، Accounting، Finance and Investment، Supply Chain Management، وMIS/BIS. أول 4 فصول مشتركة بين الكل (67 ساعة)، واختيار التخصص الفرعي بيبدأ من الفصل الخامس لحد ما تكمل 130 ساعة. تخصصك الفرعي الحالي ظاهر عندي: ${ctx.profile.minorDepartment}.'
      : 'Management is the main specialisation, with five sub-specialisations: Marketing, Accounting, Finance and Investment, Supply Chain Management, and MIS/BIS. The first four semesters (67 credits) are shared; sub-specialisation starts in semester five.';

  String _myInfo(_Ctx ctx) {
    final p = ctx.profile;
    return ctx.ar
        ? 'بياناتك الظاهرة عندي: الاسم ${p.studentName.isEmpty ? 'مش مسجل' : p.studentName}، السنة ${p.academicYear}، التخصص ${p.majorDepartment} / ${p.minorDepartment}${p.academicAdvisor.isEmpty ? '' : '، المرشد ${p.academicAdvisor}'}. مخلص ${ctx.done} من 130 ساعة ومعدلك ${ctx.gpaText}.'
        : 'Your profile: ${p.studentName}, ${p.academicYear}, ${p.majorDepartment} / ${p.minorDepartment}. ${ctx.done}/130 credits, GPA ${ctx.gpaText}.';
  }

  ChatMessage _courseAnswer(_Ctx ctx, AcademicCourse c, String q) {
    final p = ctx.profile;
    final passed = p.hasPassed(c.code);
    final grade = p.passedCoursesWithGrades[c.code];
    final current = p.currentTermCourseCodes.contains(c.code);
    final eligible = p.meetsPrerequisites(c);
    final missing =
        c.prerequisites.where((code) => !p.hasPassed(code)).toList();
    final exam = ctx.myExams.where((e) =>
        e.normalizedName == c.nameEn.trim().toLowerCase()).toList();
    final examAll = OfficialExamSchedule.exams.where((e) =>
        e.normalizedName == c.nameEn.trim().toLowerCase()).toList();
    final shownExam = exam.isNotEmpty ? exam.first : (examAll.isNotEmpty ? examAll.first : null);

    final b = StringBuffer();
    if (ctx.ar) {
      b.writeln('📖 ${c.code} - ${c.nameAr} (${c.nameEn})');
      b.writeln('• الساعات: ${c.credits} ساعة معتمدة.');
      b.writeln(c.prerequisites.isEmpty
          ? '• المتطلبات السابقة: مفيش، مادة مفتوحة.'
          : '• المتطلبات السابقة: ${c.prerequisites.join('، ')}.');
      if (c.minEarnedCredits > 0) {
        b.writeln('• شرط ساعات منجزة: ${c.minEarnedCredits} ساعة على الأقل.');
      }
      if (passed) {
        b.writeln('• حالتك: اجتزتها بتقدير $grade ✅');
      } else if (grade == 'F') {
        b.writeln('• حالتك: جبت فيها F قبل كده، وإعادتها أولوية لرفع معدلك.');
      } else if (current) {
        b.writeln('• حالتك: مسجلة عندك الترم ده 🔄');
      } else if (eligible) {
        b.writeln('• تقدر تسجلها: مستوفي متطلباتها ✅');
      } else {
        b.writeln('• لسه مش متاحة ليك: ${missing.isNotEmpty ? 'محتاج تجتاز ${missing.join('، ')} الأول' : 'محتاج توصل ${c.minEarnedCredits} ساعة منجزة وإنت عندك ${ctx.done}'}.');
      }
      if (shownExam != null) {
        b.write('• امتحانها في الجدول الحالي: ${_examLine(ctx, shownExam)}.');
      }
    } else {
      b.writeln('📖 ${c.code} - ${c.nameEn} (${c.nameAr})');
      b.writeln('• Credits: ${c.credits}.');
      b.writeln('• Prerequisites: ${c.prerequisites.isEmpty ? 'none' : c.prerequisites.join(', ')}.');
      if (passed) {
        b.writeln('• Your status: passed with $grade ✅');
      } else if (current) {
        b.writeln('• Your status: registered this term 🔄');
      } else if (eligible) {
        b.writeln('• You are eligible to register it ✅');
      } else {
        b.writeln('• Not eligible yet: ${missing.isNotEmpty ? 'pass ${missing.join(', ')} first' : 'needs ${c.minEarnedCredits} earned credits'}.');
      }
      if (shownExam != null) {
        b.write('• Exam in the current schedule: ${_examLine(ctx, shownExam)}.');
      }
    }
    return _msg(b.toString().trim(), ctx, _examChips(ctx));
  }

  ChatMessage _followUp(_Ctx ctx, String q, List<ChatMessage> history) {
    // Re-detect the previous user intent and expand on it.
    final prevUser = history.reversed.where((m) => m.isUser).toList();
    if (prevUser.isNotEmpty) {
      final prevIntent = _detectIntent(_normalize(prevUser.first.text));
      final expanded = switch (prevIntent) {
        _Intent.exams || _Intent.nearestExam => _exams(ctx, nearestOnly: false),
        _Intent.myCourses => _exams(ctx, nearestOnly: true),
        _Intent.credits || _Intent.graduation => _nextTerm(ctx),
        _Intent.gpaValue || _Intent.gpaImprove || _Intent.probation =>
          _gpaImprove(ctx),
        _Intent.registrationStatus => _registrationRules(ctx),
        _Intent.nextTerm => _registrationStatus(ctx),
        _ => null,
      };
      if (expanded != null) {
        return _msg(
            ctx.ar ? 'تمام، أكملك 👇\n$expanded' : 'Sure, here is more 👇\n$expanded',
            ctx,
            _mainChips(ctx));
      }
    }
    return _msg(
        ctx.ar
            ? 'أكملك في إيه بالظبط يا ${ctx.firstName}؟ أقدر أكمل في امتحاناتك، موادك، حالة تسجيلك، أو خطة الترم الجاي. اختار من الاقتراحات تحت أو اكتبلي اللي في بالك.'
            : 'What shall I expand on: your exams, courses, registration status, or next-term plan?',
        ctx,
        _mainChips(ctx));
  }

  String _outOfScope(_Ctx ctx, String raw) {
    final q = _normalize(raw);
    final liveTopics = ['طقس', 'جو', 'ماتش', 'كوره', 'كورة', 'اخبار', 'أخبار',
      'weather', 'football', 'news', 'سعر', 'دولار'];
    final isLive = liveTopics.any((t) => q.contains(_normalize(t)));
    if (ctx.ar) {
      return isLive
          ? 'دي حاجة محتاجة بيانات لحظية من الإنترنت، وأنا بشتغل على جهازك من غير اتصال فمش هخترعلك معلومة. اللي أقدر أجاوبك عليه بدقة هو دراستك: امتحاناتك وموادك وتسجيلك وساعاتك. تحب نبدأ بأقرب امتحان؟'
          : 'سمعتك يا ${ctx.firstName} 😄 أنا متخصص في دراستك جوه Academix، فمش هقدر أفيدك في دي زي ما هفيدك في موادك وامتحاناتك وتسجيلك. جرّب تسألني: «أقرب امتحان إمتى؟» أو «باقيلي كام ساعة؟» أو اكتب اسم أي مادة.';
    }
    return isLive
        ? 'That needs live internet data, and I run offline on your device, so I will not invent an answer. I can answer precisely about your courses, exams, credits and registration.'
        : 'I hear you 😄 I specialise in your studies inside Academix. Try asking about your nearest exam, remaining credits, or any course by name.';
  }

  // ------------------------------------------------------------- helpers

  ChatMessage _msg(String text, _Ctx ctx, List<String> chips) => ChatMessage(
        text: text,
        isUser: false,
        timestamp: ctx.clock,
        actionSuggestions: chips.isEmpty ? null : chips,
      );

  String _pick(_Ctx ctx, List<String> arOptions, List<String> enOptions) {
    final options = ctx.ar ? arOptions : enOptions;
    return options[ctx.clock.second % options.length];
  }

  List<String> _mainChips(_Ctx ctx) => ctx.ar
      ? ['أقرب امتحان إمتى؟', 'موادي إيه الترم ده؟', 'باقيلي كام ساعة؟', 'حالة تسجيلي إيه؟']
      : ['Nearest exam?', 'My courses?', 'Credits remaining?', 'Registration status?'];

  List<String> _examChips(_Ctx ctx) => ctx.ar
      ? ['جدول امتحاناتي كله', 'نصايح مذاكرة', 'موادي إيه الترم ده؟']
      : ['All my exams', 'Study tips', 'My courses?'];

  List<String> _gpaChips(_Ctx ctx) => ctx.ar
      ? ['إزاي أرفع الـGPA؟', 'أسجل إيه الترم الجاي؟', 'هل عليّ إنذار؟']
      : ['How to raise GPA?', 'Next term courses?', 'Probation status?'];

  AcademicCourse? _courseByCode(String code) {
    for (final c in AcademixCoursesCatalog.allCourses) {
      if (c.code == code) return c;
    }
    return null;
  }

  DateTime _examEnd(OfficialExam e) =>
      DateTime(e.date.year, e.date.month, e.date.day, e.session == 1 ? 11 : 16);

  String _examLine(_Ctx ctx, OfficialExam e) {
    const daysAr = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const daysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final day = ctx.ar ? daysAr[e.date.weekday - 1] : daysEn[e.date.weekday - 1];
    final time = e.session == 1
        ? (ctx.ar ? '9-11 صباحاً' : '09:00-11:00')
        : (ctx.ar ? '2-4 عصراً' : '14:00-16:00');
    return '${e.courseName} — $day ${e.date.day}/${e.date.month}/${e.date.year}، $time';
  }

  String _daysText(_Ctx ctx, OfficialExam e) {
    final today = DateTime(ctx.clock.year, ctx.clock.month, ctx.clock.day);
    final examDay = DateTime(e.date.year, e.date.month, e.date.day);
    final days = examDay.difference(today).inDays;
    if (!ctx.ar) {
      return days <= 0 ? 'today' : days == 1 ? 'tomorrow' : '$days days';
    }
    return days <= 0
        ? 'النهاردة'
        : days == 1
            ? 'بكرة'
            : days == 2
                ? 'يومين'
                : '$days يوم';
  }

  ChatMessage? _tryMath(String raw, String q, _Ctx ctx) {
    final expr = raw.replaceAll('×', '*').replaceAll('x', '*');
    final m = RegExp(r'(-?\d+(?:\.\d+)?)\s*([+\-*/])\s*(-?\d+(?:\.\d+)?)')
        .firstMatch(expr);
    final asksMath = q.contains('كام') ||
        q.contains('احسب') ||
        q.contains('how much') ||
        RegExp(r'^\s*-?\d+\s*[+\-*/]').hasMatch(raw);
    if (m == null || !asksMath) return null;
    final a = double.parse(m.group(1)!);
    final b = double.parse(m.group(3)!);
    final op = m.group(2)!;
    if (op == '/' && b == 0) {
      return _msg(ctx.ar ? 'القسمة على صفر مش معرفة رياضياً 😄' : 'Division by zero is undefined 😄',
          ctx, _mainChips(ctx));
    }
    final result = switch (op) {
      '+' => a + b,
      '-' => a - b,
      '*' => a * b,
      _ => a / b,
    };
    final shown = result == result.roundToDouble()
        ? result.toInt().toString()
        : result.toStringAsFixed(2);
    return _msg(
        ctx.ar
            ? '${m.group(1)} $op ${m.group(3)} = $shown ✅ ولو عايز حسابات دراستك، إنت مخلص ${ctx.done} من 130 وباقيلك ${ctx.remaining}.'
            : '${m.group(1)} $op ${m.group(3)} = $shown ✅',
        ctx,
        _mainChips(ctx));
  }

  bool _replyInArabic(String raw, bool isArabic) {
    if (raw.isEmpty) return isArabic;
    final arabic = RegExp(r'[\u0600-\u06FF]').allMatches(raw).length;
    final latin = RegExp(r'[A-Za-z]').allMatches(raw).length;
    if (arabic == 0 && latin > 0) return false;
    if (latin == 0 && arabic > 0) return true;
    return isArabic;
  }

  /// Normalizes Arabic spelling variants, digits and punctuation so
  /// Egyptian dialect, typos in hamza/ta-marbuta and mixed text match.
  String _normalize(String input) {
    var s = input.toLowerCase();
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < arabicDigits.length; i++) {
      s = s.replaceAll(arabicDigits[i], '$i');
    }
    s = s
        .replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '')
        .replaceAll(RegExp(r'[إأآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'[؟?.,!،؛:()\[\]{}"«»]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return s;
  }

  List<String> _tokens(String q) => q
      .split(' ')
      .where((t) => t.isNotEmpty)
      .map((t) => t.startsWith('ال') && t.length > 3 ? t.substring(2) : t)
      .toList();

  bool _tokenMatch(String a, String b) {
    if (a == b) return true;
    if (a.length >= 4 && b.length >= 4 && (a.contains(b) || b.contains(a))) {
      return true;
    }
    // One-edit typo tolerance for longer words.
    if (a.length >= 4 && b.length >= 4 && (a.length - b.length).abs() <= 1) {
      var diff = 0;
      final n = a.length < b.length ? a.length : b.length;
      for (var i = 0; i < n; i++) {
        if (a[i] != b[i]) diff++;
      }
      return diff + (a.length - b.length).abs() <= 1;
    }
    return false;
  }

  int _score(String q, List<String> phrases) {
    final tokens = _tokens(q);
    var score = 0;
    for (final phrase in phrases) {
      final p = _normalize(phrase);
      if (p.contains(' ')) {
        if (q.contains(p)) score += 3;
      } else if (tokens.any((t) => _tokenMatch(t, p))) {
        score += 2;
      }
    }
    return score;
  }

  _Intent _detectIntent(String q) {
    final scores = <_Intent, int>{
      _Intent.greeting: _score(q, ['سلام', 'اهلا', 'هلا', 'مرحبا', 'صباح الخير',
        'مساء الخير', 'هاي', 'hello', 'hi', 'hey', 'السلام عليكم']),
      _Intent.howAreYou: _score(q, ['عامل ايه', 'اخبارك', 'ازيك', 'كيفك',
        'how are you', 'عامل اي', 'ايه الاخبار']),
      _Intent.thanks: _score(q, ['شكرا', 'تسلم', 'متشكر', 'thank', 'thanks']),
      _Intent.bye: _score(q, ['مع السلامه', 'سلام', 'باي', 'bye', 'اشوفك بعدين']),
      _Intent.whoAreYou: _score(q, ['انت مين', 'مين انت', 'who are you',
        'اسمك ايه', 'انت ايه']),
      _Intent.help: _score(q, ['ساعدني', 'تقدر تعمل ايه', 'بتعمل ايه', 'help',
        'اسالك عن ايه', 'ممكن تساعدني']),
      _Intent.joke: _score(q, ['نكته', 'ضحكني', 'joke', 'قول حاجه تضحك']),
      _Intent.motivation: _score(q, ['تعبت', 'زهقت', 'محبط', 'خايف', 'قلقان',
        'مش قادر', 'ضغط', 'stressed', 'tired', 'احباط']),
      _Intent.studyTips: _score(q, ['اذاكر ازاي', 'نصايح مذاكره', 'طريقه مذاكره',
        'study tips', 'ازاي اذاكر', 'تنظيم وقت']),
      _Intent.summary: _score(q, ['ملخص', 'وضعي', 'حالتي', 'summary', 'نظره عامه',
        'انا فين', 'تقدمي']),
      _Intent.myCourses: _score(q, ['موادي', 'مواد الترم', 'مسجل ايه', 'موادى',
        'my courses', 'مواد الفصل', 'ايه المواد اللي عليا', 'جدول موادي']),
      _Intent.passedCourses: _score(q, ['اجتزت', 'نجحت في ايه', 'مواد خلصتها',
        'passed courses', 'درجاتي', 'نتايجي', 'نتيجتي']),
      _Intent.failedCourses: _score(q, ['رسبت', 'سقطت', 'مواد راسبه', 'failed',
        'مواد متاخره', 'عليا مواد من قبل']),
      _Intent.gpaValue: _score(q, ['معدلي كام', 'المعدل بتاعي', 'gpa بتاعي',
        'my gpa', 'تقديري', 'المعدل التراكمي كام']),
      _Intent.gpaImprove: _score(q, ['ارفع المعدل', 'احسن المعدل', 'ارفع gpa',
        'raise my gpa', 'ازاي ارفع', 'تحسين المعدل', 'اعلي تقديري']),
      _Intent.probation: _score(q, ['انذار', 'probation', 'warning', 'تعثر',
        'معدلي نازل', 'تحت الانذار']),
      _Intent.credits: _score(q, ['باقي كام ساعه', 'باقيلي كام', 'ساعات منجزه',
        'خلصت كام ساعه', 'remaining credits', 'كام ساعه باقي', 'ساعاتي']),
      _Intent.graduation: _score(q, ['تخرج', 'اتخرج', 'graduation', 'متطلبات التخرج',
        'هتخرج امتي', 'امتي اتخرج']),
      _Intent.capstone: _score(q, ['مشروع التخرج', 'capstone', 'graduation project']),
      _Intent.nextTerm: _score(q, ['اسجل ايه', 'تنصحني', 'ترم جاي', 'الترم القادم',
        'next term', 'recommend', 'انصحني', 'اخد ايه الترم']),
      _Intent.exams: _score(q, ['جدول الامتحانات', 'امتحاناتي', 'مواعيد الامتحانات',
        'exam schedule', 'my exams', 'الامتحانات امتي', 'جدول امتحاناتي']),
      _Intent.nearestExam: _score(q, ['اقرب امتحان', 'اول امتحان', 'nearest exam',
        'next exam', 'امتحاني الجاي', 'الامتحان الجاي']),
      _Intent.registrationStatus: _score(q, ['حاله تسجيلي', 'تسجيلي اتوافق',
        'المرشد وافق', 'registration status', 'تسجيلي وصل لفين', 'اتقبل تسجيلي',
        'قرار المرشد', 'موافقه المرشد']),
      _Intent.registrationRules: _score(q, ['مين بيسجل', 'قواعد التسجيل',
        'ازاي اسجل', 'التسجيل بيتم ازاي', 'registration rules', 'مين يسجل']),
      _Intent.roles: _score(q, ['ادوار', 'الادمن بيعمل ايه', 'المرشد بيعمل ايه',
        'roles', 'فرق بين الادمن والمرشد', 'صلاحيات']),
      _Intent.specializations: _score(q, ['تخصصات', 'تخصص فرعي', 'specialization',
        'major', 'اختار تخصص', 'التخصصات الفرعيه']),
      _Intent.creditLimits: _score(q, ['حد التسجيل', 'اقصي ساعات', 'كام ساعه اقدر اسجل',
        'credit limit', 'الحد الاقصي', 'حد ادني']),
      _Intent.myInfo: _score(q, ['بياناتي', 'انا مين', 'اسمي', 'my info',
        'سنه كام', 'انا في سنه', 'مرشدي مين']),
      _Intent.appHelp: _score(q, ['التطبيق بيعمل ايه', 'academix ايه', 'ازاي استخدم التطبيق',
        'what is academix', 'فايده التطبيق']),
      _Intent.today: _score(q, ['النهارده ايه', 'تاريخ النهارده', 'today',
        'اليوم كام']),
      _Intent.followUp: _score(q, ['وبعدين', 'كمل', 'وباقي', 'طب و', 'ليه',
        'وامتي', 'and then', 'continue', 'more']),
    };

    // A bare "امتحان" question is about exams; nearest wording wins.
    if (q.contains('امتحان') || q.contains('exam')) {
      scores[_Intent.exams] = (scores[_Intent.exams] ?? 0) + 2;
    }

    _Intent best = _Intent.unknown;
    var bestScore = 0;
    scores.forEach((intent, score) {
      if (score > bestScore) {
        best = intent;
        bestScore = score;
      }
    });
    // Very short follow-ups ("ليه؟", "وامتى؟") should use context unless a
    // specific intent scored higher.
    final followUpScore = scores[_Intent.followUp] ?? 0;
    if (q.split(' ').length <= 2 &&
        followUpScore > 0 &&
        bestScore <= followUpScore) {
      return _Intent.followUp;
    }
    return bestScore == 0 ? _Intent.unknown : best;
  }

  bool _hasCourseCode(String q) {
    final compact = q.replaceAll(' ', '');
    return AcademixCoursesCatalog.allCourses
        .any((c) => compact.contains(c.code.toLowerCase()));
  }

  AcademicCourse? _matchCourse(String q) {
    final compact = q.replaceAll(' ', '');
    for (final c in AcademixCoursesCatalog.allCourses) {
      if (compact.contains(c.code.toLowerCase())) return c;
    }
    AcademicCourse? best;
    var bestScore = 0;
    final tokens = _tokens(q).toSet();
    for (final c in AcademixCoursesCatalog.allCourses) {
      for (final name in [c.nameAr, c.nameEn]) {
        final nameTokens = _tokens(_normalize(name));
        if (nameTokens.isEmpty) continue;
        final hits = nameTokens
            .where((nt) => tokens.any((t) => _tokenMatch(t, nt)))
            .length;
        final ratio = hits / nameTokens.length;
        final score = (ratio * 10).round() + hits;
        if (hits >= 2 && ratio >= 0.6 && score > bestScore) {
          best = c;
          bestScore = score;
        }
      }
    }
    return best;
  }
}

enum _Intent {
  greeting,
  howAreYou,
  thanks,
  bye,
  whoAreYou,
  help,
  joke,
  motivation,
  studyTips,
  summary,
  myCourses,
  passedCourses,
  failedCourses,
  gpaValue,
  gpaImprove,
  probation,
  credits,
  graduation,
  capstone,
  nextTerm,
  exams,
  nearestExam,
  registrationStatus,
  registrationRules,
  roles,
  specializations,
  creditLimits,
  myInfo,
  appHelp,
  today,
  followUp,
  unknown,
}

class _Ctx {
  final AcademicProfileState profile;
  final bool ar;
  final DateTime clock;

  const _Ctx(this.profile, this.ar, this.clock);

  int get done => profile.completedCredits;
  int get remaining => profile.remainingCreditHours;
  double get gpa => profile.cumulativeGpa;
  String get gpaText => gpa.toStringAsFixed(2);

  String get firstName {
    final name = profile.studentName.trim();
    if (name.isEmpty) return ar ? 'يا بطل' : 'there';
    return name.split(' ').first;
  }

  List<AcademicCourse> get current {
    final list = <AcademicCourse>[];
    for (final code in profile.approvedTermCourseCodes) {
      for (final c in AcademixCoursesCatalog.allCourses) {
        if (c.code == code) list.add(c);
      }
    }
    list.sort((a, b) => a.code.compareTo(b.code));
    return list;
  }

  List<OfficialExam> get myExams {
    final wanted = current
        .map((c) => c.nameEn.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' '))
        .toSet();
    final exams = AdminOverridesService.effectiveExams
        .where((e) => wanted.contains(e.normalizedName))
        .toList();
    exams.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.session.compareTo(b.session);
    });
    return exams;
  }
}
