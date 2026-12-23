import 'package:flutter/material.dart';
import '../../../../core/config/supabase_config.dart';
import 'study_invites.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/university_database_service.dart';
import '../../data/academic_copilot_data.dart';

class PeerMatchingView extends StatefulWidget {
  const PeerMatchingView({super.key});

  @override
  State<PeerMatchingView> createState() => _PeerMatchingViewState();
}

class _PeerMatchingViewState extends State<PeerMatchingView> {
  final Set<String> _invitedPeerNames = {};
  List<PeerStudentMatch> _allPeers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRealClassmates();
  }

  Future<void> _loadRealClassmates() async {
    final realStudents = await UniversityDatabaseService.instance
        .getAllStudents();
    final List<PeerStudentMatch> dynamicPeers = [];
    for (final s in realStudents) {
      final name = s['name'] as String? ?? '';
      final major = s['major'] as String? ?? 'MIS';
      final courses =
          (s['courses'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          [];
      if (name.isNotEmpty) {
        dynamicPeers.add(
          PeerStudentMatch(
            name: name,
            avatar: 'assets/student_avatar.jpg',
            year: '${s['level'] ?? "Year 1"} • $major',
            strongInEn: courses.isNotEmpty
                ? courses.join(', ')
                : 'Information Systems & Analysis',
            strongInAr: courses.isNotEmpty
                ? 'مقررات: ${courses.join('، ')}'
                : 'نظم المعلومات والتحليل',
            needsHelpInEn: 'Quantitative Accounting & Statistics',
            needsHelpInAr: 'المحاسبة والإحصاء التطبيقي',
            compatibilityPercent: 95.0,
          ),
        );
      }
    }
    if (mounted) {
      setState(() {
        _allPeers = dynamicPeers;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (!SupabaseConfig.demo) return const StudyInvites();
    final peers = _allPeers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Intro banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.people_alt_rounded,
                color: AppColors.primaryRoyalBlue,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.isArabic
                          ? 'تبادل المهارات بين الزملاء (P2P Matching)'
                          : 'Peer-to-Peer Skill Swap',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryNavyDeep,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      s.isArabic
                          ? 'الذكاء الاصطناعي يربطك بزملاء في نفس دفعتك متفوقين في المواد التي تحتاج مساعدة بها، ولديهم نقاط ضعف في المواد التي تتفوق بها.'
                          : 'AI matches you with classmates who excel in courses you need support in, and who need help where you excel.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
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

        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryRoyalBlue,
              ),
            ),
          )
        else if (peers.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Center(
              child: Column(
                children: [
                  const Icon(
                    Icons.group_outlined,
                    size: 40,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.isArabic
                        ? 'لا يوجد زملاء دراسة مسجلين حالياً'
                        : 'No registered peers yet',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.isArabic
                        ? 'سيظهر زملاؤك في نفس التخصص والمقررات تلقائياً هنا فور تسجيلهم لمقررات الفصل.'
                        : 'Your cohort peers taking the same courses will automatically appear here once registered.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...peers.map((peer) {
            final isInvited = _invitedPeerNames.contains(peer.name);
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                border: Border.all(color: AppColors.borderSubtle),
                boxShadow: AppDimensions.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row: Avatar, Name, Compatibility Badge
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primaryRoyalBlue.withValues(
                          alpha: 0.1,
                        ),
                        child: Text(
                          peer.name
                              .split(' ')
                              .map((e) => e.isNotEmpty ? e[0] : '')
                              .take(2)
                              .join(),
                          style: const TextStyle(
                            color: AppColors.primaryRoyalBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              peer.name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textMain,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              peer.year,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentTealLight,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusPill,
                          ),
                        ),
                        child: Text(
                          '${peer.compatibilityPercent.toInt()}% ${s.isArabic ? "توافق" : "Match"}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accentTeal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Strengths swap info
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.scaffoldBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.arrow_upward_rounded,
                              size: 16,
                              color: Color(0xFF16A34A),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMain,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: s.isArabic
                                          ? 'يقدر يساعدك في: '
                                          : 'Can teach you: ',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text: s.isArabic
                                          ? peer.strongInAr
                                          : peer.strongInEn,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.favorite_border_rounded,
                              size: 16,
                              color: Color(0xFFE11D48),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMain,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: s.isArabic
                                          ? 'يحتاج دعمك في: '
                                          : 'Wants help with: ',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text: s.isArabic
                                          ? peer.needsHelpInAr
                                          : peer.needsHelpInEn,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Connect button
                  SizedBox(
                    width: double.infinity,
                    height: 38,
                    child: isInvited
                        ? ElevatedButton.icon(
                            icon: const Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: Text(
                              s.isArabic
                                  ? 'تم إرسال الدعوة (بانتظار الرد)'
                                  : 'Invite Sent (Pending)',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              _showCancelInviteDialog(context, peer, s);
                            },
                          )
                        : ElevatedButton.icon(
                            icon: const Icon(
                              Icons.send_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: Text(
                              s.isArabic
                                  ? 'طلب جلسة مذاكرة مشتركة'
                                  : 'Invite to Study Session',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryRoyalBlue,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              _showStudyInviteDialog(context, peer, s);
                            },
                          ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _showStudyInviteDialog(
    BuildContext context,
    PeerStudentMatch peer,
    AppStrings s,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(
              Icons.handshake_outlined,
              color: AppColors.primaryRoyalBlue,
            ),
            const SizedBox(width: 8),
            Text(
              s.isArabic ? 'دعوة مذاكرة وتبادل مهارات' : 'Peer Study Request',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          s.isArabic
              ? 'هل ترغب في إرسال طلب تعاون دراسي مع الزميل ${peer.name} لتبادل الشرح في مادة (${peer.strongInAr})؟'
              : 'Send a peer collaboration invitation to ${peer.name} to exchange study support in ${peer.strongInEn}?',
          style: const TextStyle(fontSize: 12.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _invitedPeerNames.add(peer.name);
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    s.isArabic
                        ? 'تم إرسال دعوة المذاكرة بنجاح إلى ${peer.name}!'
                        : 'Study invitation successfully sent to ${peer.name}!',
                  ),
                  backgroundColor: AppColors.accentTeal,
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryRoyalBlue,
            ),
            child: Text(
              s.isArabic ? 'إرسال الدعوة' : 'Send Invite',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showCancelInviteDialog(
    BuildContext context,
    PeerStudentMatch peer,
    AppStrings s,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          s.isArabic ? 'إدارة دعوة المذاكرة' : 'Manage Study Request',
        ),
        content: Text(
          s.isArabic
              ? 'تم إرسال دعوة المذاكرة للزميل ${peer.name}. هل تريد إلغاء الدعوة؟'
              : 'Study invitation was sent to ${peer.name}. Do you want to cancel the request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.isArabic ? 'إبقاء الدعوة' : 'Keep Request'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _invitedPeerNames.remove(peer.name);
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    s.isArabic
                        ? 'تم إلغاء الدعوة بنجاح'
                        : 'Invitation canceled successfully',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructiveRed,
            ),
            child: Text(
              s.isArabic ? 'إلغاء الدعوة' : 'Cancel Request',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
