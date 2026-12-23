import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../data/ai_advising_service.dart';
import '../../data/gemini_chat_service.dart';

class AiAdvisingChatbotModal extends StatefulWidget {
  final AcademicProfileState profileState;

  const AiAdvisingChatbotModal({
    super.key,
    required this.profileState,
  });

  static void show(BuildContext context, AcademicProfileState profileState) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AiAdvisingChatbotModal(profileState: profileState),
    );
  }

  @override
  State<AiAdvisingChatbotModal> createState() => _AiAdvisingChatbotModalState();
}

class _AiAdvisingChatbotModalState extends State<AiAdvisingChatbotModal> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _initializedWelcome = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedWelcome) {
      _initializedWelcome = true;
      final isArabic = AppStrings.of(context).isArabic;
      final welcome = AiAdvisingService.instance.generateResponse(
        query: '',
        profile: widget.profileState,
        isArabic: isArabic,
      );
      _messages.add(welcome);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage(String text, bool isArabic) async {
    final query = text.trim();
    if (query.isEmpty) return;

    _controller.clear();
    setState(() {
      _messages.add(
        ChatMessage(
          text: query,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      _isTyping = true;
    });

    _scrollToBottom();

    // Real model first (Gemini Flash-Lite via the academix-chat Edge
    // Function). Any failure - secret not added yet, quota, offline,
    // timeout - returns null and the on-device engine answers instead,
    // with no error shown to the student.
    final historySnapshot = List<ChatMessage>.from(_messages);
    final remoteReply = await GeminiChatService.instance.tryReply(
      message: query,
      profile: widget.profileState,
      history: historySnapshot,
    );

    if (!mounted) return;

    final response = remoteReply != null
        ? ChatMessage(
            text: remoteReply,
            isUser: false,
            timestamp: DateTime.now(),
          )
        : AiAdvisingService.instance.generateResponse(
            query: query,
            profile: widget.profileState,
            isArabic: isArabic,
            history: historySnapshot,
          );

    setState(() {
      _isTyping = false;
      _messages.add(response);
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusModal),
        ),
      ),
      child: Column(
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppDimensions.radiusModal),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.psychology_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: AppColors.emeraldGreen,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                isArabic
                                    ? 'مساعد استشاري (ليس جهة رسمية)'
                                    : 'Advisory Assistant (not official)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textMain,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Online',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.primaryRoyalBlue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isArabic
                                ? 'استشارات فورية بناءً على سجلك الأكاديمي ولائحة الكلية'
                                : 'Live counsel based on your record & catalog rules',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.restart_alt_rounded, size: 22),
                      tooltip: isArabic ? 'محادثة جديدة' : 'New chat',
                      onPressed: () {
                        setState(() {
                          _messages
                            ..clear()
                            ..add(
                              AiAdvisingService.instance.generateResponse(
                                query: '',
                                profile: widget.profileState,
                                isArabic: isArabic,
                              ),
                            );
                        });
                        _scrollToBottom();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 22),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Messages View
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isTyping) {
                  return _buildTypingIndicator(isArabic);
                }
                final msg = _messages[index];
                return _buildMessageBubble(msg, isArabic);
              },
            ),
          ),

          // Quick Suggested Prompts Chips
          Container(
            height: 38,
            margin: const EdgeInsets.only(bottom: 6),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _buildQuickChip(
                  isArabic ? 'تنصحني أسجل إيه الترم الجاي؟' : 'Next term courses?',
                  isArabic,
                ),
                _buildQuickChip(
                  isArabic ? 'إزاي أرفع الـ GPA بتاعي؟' : 'How to boost GPA?',
                  isArabic,
                ),
                _buildQuickChip(
                  isArabic ? 'كم ساعة متبقية للتخرج؟' : 'Graduation audit?',
                  isArabic,
                ),
                _buildQuickChip(
                  isArabic ? 'هل عليّ إنذار أكاديمي؟' : 'Probation status?',
                  isArabic,
                ),
                _buildQuickChip(
                  isArabic ? 'أقرب امتحان إمتى؟' : 'Nearest exam?',
                  isArabic,
                ),
                _buildQuickChip(
                  isArabic ? 'موادي إيه الترم ده؟' : 'My courses?',
                  isArabic,
                ),
                _buildQuickChip(
                  isArabic ? 'حالة تسجيلي إيه؟' : 'Registration status?',
                  isArabic,
                ),
                _buildQuickChip(
                  isArabic ? 'جدول امتحاناتي كله' : 'All my exams',
                  isArabic,
                ),
              ],
            ),
          ),

          // Input Bar
          Container(
            padding: EdgeInsets.only(
              left: 12,
              right: 12,
              top: 8,
              bottom: MediaQuery.of(context).viewInsets.bottom + 12,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (v) => _sendMessage(v, isArabic),
                    decoration: InputDecoration(
                      hintText: isArabic
                          ? 'اسأل المرشد (مثلاً: تنصحني بإيه لو الـ GPA 2.3؟)...'
                          : 'Ask your advisor (e.g. recommend courses)...',
                      hintStyle: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                      filled: true,
                      fillColor: AppColors.scaffoldBackground,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppColors.primaryRoyalBlue,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.primaryRoyalBlue,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => _sendMessage(_controller.text, isArabic),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickChip(String label, bool isArabic) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        backgroundColor: const Color(0xFFEFF6FF),
        side: const BorderSide(color: Color(0xFFBFDBFE)),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.primaryRoyalBlue,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () => _sendMessage(label, isArabic),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isArabic) {
    final isUser = msg.isUser;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: const Color(0xFFEFF6FF),
              child: const Icon(
                Icons.auto_awesome,
                color: AppColors.primaryRoyalBlue,
                size: 15,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppColors.primaryRoyalBlue
                        : AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(14),
                      topRight: const Radius.circular(14),
                      bottomLeft: Radius.circular(isUser ? 14 : 2),
                      bottomRight: Radius.circular(isUser ? 2 : 14),
                    ),
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: isUser ? Colors.white : AppColors.textMain,
                    ),
                  ),
                ),
                if (msg.actionSuggestions != null &&
                    msg.actionSuggestions!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: msg.actionSuggestions!.map((sug) {
                      return InkWell(
                        onTap: () => _sendMessage(sug, isArabic),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Text(
                            '💬 $sug',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.primaryRoyalBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.primaryNavyDeep,
              child: const Icon(
                Icons.person,
                color: Colors.white,
                size: 15,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(bool isArabic) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: const Color(0xFFEFF6FF),
            child: const Icon(
              Icons.auto_awesome,
              color: AppColors.primaryRoyalBlue,
              size: 15,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryRoyalBlue,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isArabic
                      ? 'المرشد يحلل خطتك الدراسية...'
                      : 'Advisor analyzing curriculum...',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
