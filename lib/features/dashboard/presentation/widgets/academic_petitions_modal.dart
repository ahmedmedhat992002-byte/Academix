import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/models/academic_petition.dart';
import '../../../../core/services/academic_petitions_service.dart';
import '../../../academic_copilot/data/gemini_chat_service.dart';
import '../../../academic_copilot/presentation/widgets/tool_source_badge.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class AcademicPetitionsModal extends StatefulWidget {
  final AcademicProfileState profileState;
  const AcademicPetitionsModal({super.key, required this.profileState});

  static void show(BuildContext context, AcademicProfileState profileState) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AcademicPetitionsModal(profileState: profileState),
    );
  }

  @override
  State<AcademicPetitionsModal> createState() => _AcademicPetitionsModalState();
}

class _AcademicPetitionsModalState extends State<AcademicPetitionsModal>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  PetitionType _selectedType = PetitionType.gradeAppeal;
  String _selectedCourse = 'عام (General)';
  DateTime _incidentDate = DateTime.now();
  final _reasonCtrl = TextEditingController();
  bool _isSubmitting = false;
  bool _isDrafting = false;
  bool _hasDraft = false;
  bool _isAiDraft = false;

  List<AcademicPetition> _myPetitions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadMyPetitions();
    AcademicPetitionsService.petitionsNotifier.addListener(_onUpdated);
  }

  @override
  void dispose() {
    AcademicPetitionsService.petitionsNotifier.removeListener(_onUpdated);
    _tabController.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _onUpdated() {
    if (mounted) _loadMyPetitions();
  }

  Future<void> _pickIncidentDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _incidentDate,
      firstDate: now.subtract(const Duration(days: 180)),
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked != null && mounted) {
      setState(() => _incidentDate = picked);
    }
  }

  Future<void> _draftPetition(bool isArabic) async {
    setState(() => _isDrafting = true);
    final dateStr =
        '${_incidentDate.day}/${_incidentDate.month}/${_incidentDate.year}';
    final petitionInfo = AcademicPetition(
      id: '',
      studentId: '',
      studentName: '',
      type: _selectedType,
      courseCode: _selectedCourse,
      reason: '',
      submittedAt: DateTime.now(),
    );
    final typeTitle =
        isArabic ? petitionInfo.typeTitleAr() : petitionInfo.typeTitleEn();
    final briefNotes = _reasonCtrl.text.trim();

    final res = await GeminiChatService.instance.tryToolJson(
      tool: 'academic_petition',
      profile: widget.profileState,
      input: {
        'petitionType': typeTitle,
        'course': _selectedCourse,
        'date': dateStr,
        'notes': briefNotes,
      },
    );
    if (!mounted) return;
    if (res != null &&
        res['draft'] is String &&
        res['draft'].toString().trim().isNotEmpty) {
      final name = widget.profileState.studentName.trim();
      final id = widget.profileState.studentId.trim();
      var text = res['draft'].toString().trim();
      if (name.isNotEmpty) text = text.replaceAll('[اسم الطالب]', name);
      if (id.isNotEmpty) text = text.replaceAll('[الرقم الأكاديمي]', id);
      _reasonCtrl.text = text;
      setState(() {
        _isDrafting = false;
        _hasDraft = true;
        _isAiDraft = true;
      });
      return;
    }

    // Local structured draft fallback
    final studentLabel = widget.profileState.studentName.trim().isNotEmpty
        ? widget.profileState.studentName.trim()
        : (isArabic ? 'الطالب' : 'Student');
    final idLabel = widget.profileState.studentId.trim().isNotEmpty
        ? widget.profileState.studentId.trim()
        : '—';
    final reasonPart = briefNotes.isNotEmpty
        ? briefNotes
        : (isArabic
            ? 'يرجى توضيح السبب أو المبرر هنا قبل الإرسال.'
            : 'Please insert specific circumstances here before submitting.');

    final localDraft = isArabic
        ? 'السيد المرشد الأكاديمي / إدارة Academix الموقرة،\n'
            'تحية طيبة وبعد،\n'
            'أرفع لسيادتكم طلب ($typeTitle) بخصوص المقرر: $_selectedCourse، وذلك عن الواقعة/الموعد بتاريخ $dateStr.\n'
            'التفاصيل والمبررات: $reasonPart\n'
            'علماً بأن الساعات المنجزة حالياً: ${widget.profileState.completedCredits} من ${widget.profileState.graduationCreditHours} ساعة.\n'
            'وتفضلوا بقبول فائق الاحترام.\n'
            'مقدمه: $studentLabel (الرقم الأكاديمي: $idLabel)'
        : 'To Academic Advising / Academix Administration,\n'
            'I am submitting a $typeTitle request regarding $_selectedCourse for date $dateStr.\n'
            'Details: $reasonPart\n'
            'Completed credits: ${widget.profileState.completedCredits}/${widget.profileState.graduationCreditHours}.\n'
            'Submitted by: $studentLabel (ID: $idLabel)';

    _reasonCtrl.text = localDraft;
    setState(() {
      _isDrafting = false;
      _hasDraft = true;
      _isAiDraft = false;
    });
  }

  Future<void> _loadMyPetitions() async {
    final list = await AcademicPetitionsService.instance.getStudentPetitions(
      widget.profileState.studentId,
    );
    if (mounted) setState(() => _myPetitions = list);
  }

  Future<void> _submitPetition(bool isArabic) async {
    final reason = _reasonCtrl.text.trim();
    if (reason.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى كتابة شرح وافٍ للالتماس (10 أحرف على الأقل)'
                : 'Please provide detailed reason (at least 10 chars)',
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final petition = AcademicPetition(
      id: 'pet_${DateTime.now().millisecondsSinceEpoch}',
      studentId: widget.profileState.studentId,
      studentName: widget.profileState.studentName.isNotEmpty
          ? widget.profileState.studentName
          : (isArabic ? 'طالب' : 'Student'),
      type: _selectedType,
      courseCode: _selectedCourse,
      reason: reason,
      submittedAt: DateTime.now(),
    );

    await AcademicPetitionsService.instance.submitPetition(petition);
    _reasonCtrl.clear();
    setState(() => _isSubmitting = false);

    if (mounted) {
      _tabController.animateTo(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تم إرسال الالتماس الأكاديمي بنجاح وهو قيد المراجعة 🟢' : 'Petition submitted successfully for review 🟢',
          ),
          backgroundColor: AppColors.accentTeal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final enrolled = widget.profileState.currentTermCourseCodes.toList();
    final courseOptions = ['عام (General)', ...enrolled];

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.gavel_rounded,
                            color: AppColors.primaryRoyalBlue,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ar ? 'الالتماسات والتظلمات الأكاديمية' : 'Academic Petitions & Appeals',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textMain,
                              ),
                            ),
                            Text(
                              ar ? 'أعذار الغياب، تظلمات الدرجات، وطلبات السحب الرسمي' : 'Absence excuses, grade appeals & course withdrawals',
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // TabBar
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: AppColors.primaryRoyalBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.textMuted,
                    tabs: [
                      Tab(text: ar ? 'تقديم التماس جديد' : 'New Petition'),
                      Tab(text: ar ? 'طلباتي (${_myPetitions.length})' : 'My Petitions (${_myPetitions.length})'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // TabBarView
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Submit Form
                ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      ar ? 'نوع الالتماس أو الطلب الأكاديمي:' : 'Petition Category:',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<PetitionType>(
                          value: _selectedType,
                          isExpanded: true,
                          items: PetitionType.values.map((t) {
                            final petitionInfo = AcademicPetition(
                              id: '',
                              studentId: '',
                              studentName: '',
                              type: t,
                              courseCode: '',
                              reason: '',
                              submittedAt: DateTime.now(),
                            );
                            return DropdownMenuItem(
                              value: t,
                              child: Text(ar ? petitionInfo.typeTitleAr() : petitionInfo.typeTitleEn(), style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedType = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      ar ? 'المقرر المعني (إن وجد):' : 'Related Course:',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: courseOptions.contains(_selectedCourse) ? _selectedCourse : courseOptions.first,
                          isExpanded: true,
                          items: courseOptions.map((c) {
                            return DropdownMenuItem(
                              value: c,
                              child: Text(c, style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedCourse = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          ar ? 'تاريخ الواقعة / الامتحان:' : 'Incident / Exam Date:',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickIncidentDate,
                          icon: const Icon(Icons.calendar_today_outlined, size: 15),
                          label: Text(
                            '${_incidentDate.day}/${_incidentDate.month}/${_incidentDate.year}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            ar ? 'نص الالتماس (قابل للتعديل):' : 'Petition Text (Editable):',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (_hasDraft || _isDrafting)
                          ToolSourceBadge(
                            isAi: _isAiDraft,
                            isArabic: ar,
                            isLoading: _isDrafting,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _reasonCtrl,
                      maxLines: 6,
                      decoration: InputDecoration(
                        hintText: ar
                            ? 'اكتب السبب باختصار ثم اضغط "صياغة مسودة الالتماس" أو اكتب النص كاملاً...'
                            : 'Enter brief reason then tap "Draft Petition" or write full text...',
                        filled: true,
                        fillColor: AppColors.scaffoldBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _isDrafting ? null : () => _draftPetition(ar),
                      icon: const Icon(Icons.auto_awesome, size: 17),
                      label: Text(
                        _hasDraft
                            ? (ar ? 'إعادة صياغة مسودة الالتماس' : 'Regenerate Draft')
                            : (ar ? 'صياغة مسودة الالتماس' : 'Draft Petition Text'),
                      ),
                    ),
                    const SizedBox(height: 14),

                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryRoyalBlue,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSubmitting ? null : () => _submitPetition(ar),
                      icon: _isSubmitting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(
                        ar ? 'إرسال الالتماس رسمياً' : 'Submit Official Petition',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),

                // 2. My Petitions List
                _myPetitions.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.assignment_turned_in_outlined, size: 48, color: AppColors.textMuted),
                              const SizedBox(height: 10),
                              Text(
                                ar ? 'لا توجد التماسات أو تظلمات مسجلة' : 'No petitions submitted yet',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ar ? 'يمكنك تقديم التماس جديد وسيقوم المرشد بالبت فيه.' : 'Submit a petition anytime for academic evaluation.',
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _myPetitions.length,
                        itemBuilder: (ctx, i) {
                          final p = _myPetitions[i];
                          final isApproved = p.status == 'approved';
                          final isRejected = p.status == 'rejected';

                          return Card(
                            elevation: 0.5,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isApproved
                                    ? const Color(0xFF86EFAC)
                                    : isRejected
                                        ? const Color(0xFFFCA5A5)
                                        : const Color(0xFFE2E8F0),
                              ),
                            ),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        ar ? p.typeTitleAr() : p.typeTitleEn(),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: isApproved
                                              ? const Color(0xFFF0FDF4)
                                              : isRejected
                                                  ? const Color(0xFFFEF2F2)
                                                  : const Color(0xFFEFF6FF),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          p.statusTitleAr(),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: isApproved
                                                ? const Color(0xFF166534)
                                                : isRejected
                                                    ? AppColors.destructiveRed
                                                    : AppColors.primaryRoyalBlue,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${ar ? "المقرر:" : "Course:"} ${p.courseCode}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.primaryRoyalBlue, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.reason,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMain, height: 1.4),
                                  ),
                                  if (p.advisorFeedback != null && p.advisorFeedback!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.scaffoldBackground,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0xFFE2E8F0)),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.comment_outlined, size: 14, color: AppColors.textMuted),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              '${ar ? "رد المرشد:" : "Advisor Response:"} ${p.advisorFeedback}',
                                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
