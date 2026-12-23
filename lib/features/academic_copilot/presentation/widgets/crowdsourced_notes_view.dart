import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/constants/app_colors.dart';
import 'shared_note_files.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/academic_copilot_data.dart';
import '../../../../core/utils/friendly_error.dart';

class CrowdsourcedNotesView extends StatefulWidget {
  const CrowdsourcedNotesView({super.key});

  @override
  State<CrowdsourcedNotesView> createState() => _CrowdsourcedNotesViewState();
}

class _CrowdsourcedNotesViewState extends State<CrowdsourcedNotesView> {
  final List<CrowdsourcedNoteItem> _notes = AcademicCopilotRepository.crowdsourcedNotes;
  String _selectedFilter = 'RECOMMENDED';

  void _toggleUpvote(int index) {
    setState(() {
      final note = _notes[index];
      _notes[index] = CrowdsourcedNoteItem(
        id: note.id,
        department: note.department,
        courseCode: note.courseCode,
        courseName: note.courseName,
        authorName: note.authorName,
        title: note.title,
        pages: note.pages,
        upvotes: note.isUpvoted ? note.upvotes - 1 : note.upvotes + 1,
        badge: note.badge,
        summaryPreview: note.summaryPreview,
        resourceUrl: note.resourceUrl,
        isUpvoted: !note.isUpvoted,
      );
    });
  }

  void _showUploadModal(BuildContext context, AppStrings s) {
    final titleController = TextEditingController();
    String? pickedFileName;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
            ),
            padding: const EdgeInsets.all(20),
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
                    const Icon(Icons.cloud_upload_rounded, color: AppColors.primaryRoyalBlue),
                    const SizedBox(width: 8),
                    Text(
                      s.isArabic ? 'مشاركة ملخص مع الدفعة' : 'Share Course Summary',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textMain),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.isArabic
                      ? 'ارفع ملخصك أو خرائطك الذهنية لتفيد زملاءك، وكل تصويت إيجابي يمنحك شارات تفوق وBadges في ملفك الأكاديمي.'
                      : 'Share your summaries or mind-maps with peers. Earn distinction badges as peers upvote your notes.',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted, height: 1.4),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: s.isArabic ? 'عنوان الملخص' : 'Summary Title',
                    hintText: s.isArabic ? 'مثال: ملخص مراجعة شاملة ومسائل محلولة' : 'e.g. Comprehensive review and solved exercises',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    try {
                      final files = await FilePicker.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['pdf', 'docx', 'doc'],
                      );
                      if (files.isNotEmpty) {
                        setModalState(() {
                          pickedFileName = files.first.name;
                        });
                      }
                    } catch (_) {}
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.borderSubtle, style: BorderStyle.solid),
                      borderRadius: BorderRadius.circular(8),
                      color: AppColors.scaffoldBackground,
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.picture_as_pdf_outlined, size: 36, color: AppColors.destructiveRed),
                        const SizedBox(height: 6),
                        Text(
                          pickedFileName ?? (s.isArabic ? 'اضغط لاختيار ملف PDF من جهازك' : 'Tap to select PDF file'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: pickedFileName != null ? AppColors.accentTeal : AppColors.textMain,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        const Text('PDF, DOCX (Max 25 MB)', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    final enteredTitle = titleController.text.trim();
                    if (enteredTitle.isNotEmpty) {
                      final profile = context.read<AcademicProfileCubit>().state;
                      final activeCourse = profile.currentTermCourseCodes.isNotEmpty
                          ? profile.currentTermCourseCodes.first
                          : 'BIS201';
                      final author = profile.studentName.isNotEmpty
                          ? profile.studentName
                          : (s.isArabic ? 'أنت (طالب جامعي)' : 'You (Student)');
                      setState(() {
                        _notes.insert(
                          0,
                          CrowdsourcedNoteItem(
                            id: 'n_${DateTime.now().millisecondsSinceEpoch}',
                            courseCode: activeCourse,
                            courseName: pickedFileName ?? (s.isArabic ? 'ملخص دراسي معتمد' : 'Verified Study Summary'),
                            authorName: author,
                            title: enteredTitle,
                            pages: 12,
                            upvotes: 1,
                            badge: 'New 🌟',
                            isUpvoted: true,
                          ),
                        );
                      });
                    }
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(s.isArabic ? 'تم نشر ملخصك بنجاح في بنك مصادر الدفعة!' : 'Summary uploaded successfully!'),
                        backgroundColor: AppColors.accentTeal,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryRoyalBlue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    s.isArabic ? 'نشر الملخص الآن' : 'Publish Summary',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? Colors.white : AppColors.textMain,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primaryRoyalBlue,
      backgroundColor: AppColors.surfaceSecondary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
      onSelected: (_) => setState(() => _selectedFilter = key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (!SupabaseConfig.demo) {
      return const SharedNoteFiles();
    }
    final userMajor = context.watch<AcademicProfileCubit>().state.majorDepartment;

    final displayedNotes = List<CrowdsourcedNoteItem>.from(_notes);
    if (_selectedFilter == 'RECOMMENDED') {
      displayedNotes.sort((a, b) {
        final aMatch = a.department.toUpperCase() == userMajor.toUpperCase() ? 1 : 0;
        final bMatch = b.department.toUpperCase() == userMajor.toUpperCase() ? 1 : 0;
        if (aMatch != bMatch) {
          return bMatch.compareTo(aMatch);
        }
        return b.upvotes.compareTo(a.upvotes);
      });
    } else if (_selectedFilter != 'ALL') {
      displayedNotes.retainWhere((n) => n.department.toUpperCase() == _selectedFilter.toUpperCase());
      displayedNotes.sort((a, b) => b.upvotes.compareTo(a.upvotes));
    } else {
      displayedNotes.sort((a, b) => b.upvotes.compareTo(a.upvotes));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Action Bar: Upload Note button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  const Icon(Icons.star_rounded, color: Color(0xFFEAB308), size: 20),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      s.isArabic ? 'بنك مصادر وتلخيصات الدفعة' : 'Crowdsourced Top Notes',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => _showUploadModal(context, s),
              icon: const Icon(Icons.add, size: 16, color: AppColors.primaryRoyalBlue),
              label: Text(
                s.isArabic ? 'رفع ملخص' : 'Upload',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryRoyalBlue),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Active Major Badge
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: [
              const Icon(Icons.school_rounded, size: 18, color: AppColors.primaryRoyalBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.isArabic
                      ? 'تخصصك الأكاديمي: $userMajor (إبراز ملخصات ومراجع التخصص)'
                      : 'Your Major: $userMajor (Prioritizing major courses)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryNavyDeep),
                ),
              ),
            ],
          ),
        ),

        // Filter Chips Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('RECOMMENDED', s.isArabic ? 'الأقرب لتخصصي 🎯' : 'For My Major 🎯'),
              const SizedBox(width: 6),
              _buildFilterChip('ALL', s.isArabic ? 'كافة التخصصات' : 'All Majors'),
              const SizedBox(width: 6),
              _buildFilterChip('MIS', 'MIS / BIS'),
              const SizedBox(width: 6),
              _buildFilterChip('Accounting', s.isArabic ? 'المحاسبة' : 'Accounting'),
              const SizedBox(width: 6),
              _buildFilterChip('Management', s.isArabic ? 'إدارة الأعمال' : 'Management'),
              const SizedBox(width: 6),
              _buildFilterChip('Finance', s.isArabic ? 'التمويل' : 'Finance'),
              const SizedBox(width: 6),
              _buildFilterChip('Marketing', s.isArabic ? 'التسويق' : 'Marketing'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        ...displayedNotes.map((note) {
          final originalIndex = _notes.indexOf(note);
          final isUserMajorNote = note.department.toUpperCase() == userMajor.toUpperCase();

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
              border: Border.all(
                color: isUserMajorNote ? AppColors.primaryRoyalBlue.withValues(alpha: 0.3) : AppColors.borderSubtle,
                width: isUserMajorNote ? 1.5 : 1.0,
              ),
              boxShadow: AppDimensions.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Department & Badge Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isUserMajorNote ? const Color(0xFFDBEAFE) : AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        note.department,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isUserMajorNote ? AppColors.primaryRoyalBlue : AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                        ),
                        child: Text(
                          note.badge,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Course Code & Name
                Text(
                  '${note.courseCode} • ${note.courseName}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryRoyalBlue,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Note Title
                Text(
                  note.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),

                // Author and Pages
                Row(
                  children: [
                    const Icon(Icons.person_outline, size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        note.authorName,
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.menu_book_outlined, size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      '${note.pages} ${s.isArabic ? "صفحة" : "pages"}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Upvote & Preview action row
                Row(
                  children: [
                    // Upvote button
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        if (originalIndex != -1) {
                          _toggleUpvote(originalIndex);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: note.isUpvoted ? AppColors.primaryRoyalBlue : AppColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: note.isUpvoted ? AppColors.primaryRoyalBlue : AppColors.borderSubtle,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              note.isUpvoted ? Icons.thumb_up : Icons.thumb_up_alt_outlined,
                              size: 15,
                              color: note.isUpvoted ? Colors.white : AppColors.textMain,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${note.upvotes}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: note.isUpvoted ? Colors.white : AppColors.textMain,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Preview / Download button
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.file_download_outlined, size: 16),
                        label: Text(s.isArabic ? 'معاينة وتحميل الملخص' : 'Download Summary'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _showNotePreviewSheet(context, note, s),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _showNotePreviewSheet(BuildContext context, CrowdsourcedNoteItem note, AppStrings s) {
    bool isDownloading = false;
    bool isDownloaded = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
            ),
            padding: const EdgeInsets.all(24),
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
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.picture_as_pdf, color: AppColors.destructiveRed, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            note.title,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textMain),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${note.courseCode} • ${note.courseName}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.primaryRoyalBlue, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNoteStatItem(Icons.person_outline, s.isArabic ? 'المعد' : 'Author', note.authorName),
                      _buildNoteStatItem(Icons.menu_book_outlined, s.isArabic ? 'الصفحات' : 'Pages', '${note.pages}'),
                      _buildNoteStatItem(Icons.thumb_up_alt_outlined, s.isArabic ? 'التأييد' : 'Upvotes', '${note.upvotes}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.isArabic ? 'محتويات وأهم نقاط الملخص:' : 'Summary Highlights:',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain),
                ),
                const SizedBox(height: 8),
                Text(
                  note.summaryPreview.isNotEmpty
                      ? note.summaryPreview
                      : (s.isArabic
                          ? '• شرح شامل للمفاهيم والمصطلحات الأساسية المقررة.\n• أسئلة امتحانات سابقة ونماذج تطبيقية محلولة.\n• خرائط ذهنية لتلخيص محتوى الميدترم والفاينال.'
                          : '• Comprehensive explanation of core lectures and concepts.\n• Past midterm questions with complete model answers.\n• Concept mind-maps for quick exam revision.'),
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.5),
                ),
                const SizedBox(height: 20),
                if (note.resourceUrl.isNotEmpty) ...[
                  SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.open_in_new_rounded, color: Colors.white, size: 18),
                      label: Text(
                        s.isArabic ? 'فتح المرجع والملخص الأكاديمي 🌐' : 'Open Academic Guide & Reference',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryRoyalBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () async {
                        final uri = Uri.parse(note.resourceUrl);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (isDownloading)
                  const Column(
                    children: [
                      LinearProgressIndicator(color: AppColors.primaryRoyalBlue),
                      SizedBox(height: 8),
                      Text('Downloading summary PDF...', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  )
                else
                  SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      icon: Icon(
                        isDownloaded ? Icons.check_circle_outline : Icons.file_download_rounded,
                        color: isDownloaded ? const Color(0xFF16A34A) : AppColors.primaryRoyalBlue,
                      ),
                      label: Text(
                        isDownloaded
                            ? (s.isArabic ? 'تم تجهيز الملخص' : 'Summary prepared')
                            : (s.isArabic ? 'تصدير الملخص (PDF)' : 'Export summary PDF'),
                        style: TextStyle(
                          color: isDownloaded ? const Color(0xFF16A34A) : AppColors.primaryRoyalBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: isDownloaded
                          ? null
                          : () async {
                              setSheetState(() => isDownloading = true);
                              try {
                                final doc = pw.Document();
                                final font = await PdfGoogleFonts.cairoRegular();
                                doc.addPage(pw.MultiPage(textDirection: s.isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
                                  theme: pw.ThemeData.withFont(base: font), build: (_) => [pw.Text(note.title), pw.Text(note.summaryPreview), pw.Text(note.resourceUrl)]));
                                await Printing.sharePdf(bytes: await doc.save(), filename: 'study-note.pdf');
                              } catch (error) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(error))));
                                setSheetState(() => isDownloading = false);
                                return;
                              }
                              if (!context.mounted) return;
                              setSheetState(() {
                                isDownloading = false;
                                isDownloaded = true;
                              });
                            },
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNoteStatItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 18, color: AppColors.textMuted),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }
}
