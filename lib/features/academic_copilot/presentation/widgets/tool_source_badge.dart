import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// Displays whether a tool result came from remote AI (`تحليل ذكي (AI)`)
/// or the on-device local engine (`نتيجة محلية`).
class ToolSourceBadge extends StatelessWidget {
  final bool isAi;
  final bool isArabic;
  final bool isLoading;

  const ToolSourceBadge({
    super.key,
    required this.isAi,
    required this.isArabic,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryRoyalBlue,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              isArabic ? 'جاري التحليل...' : 'Analyzing...',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryRoyalBlue,
              ),
            ),
          ],
        ),
      );
    }

    final bg = isAi ? const Color(0xFFCCFBF1) : const Color(0xFFFEF3C7);
    final border = isAi ? const Color(0xFF99F6E4) : const Color(0xFFFDE68A);
    final fg = isAi ? const Color(0xFF0F766E) : const Color(0xFF92400E);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAi ? Icons.auto_awesome : Icons.memory_rounded,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 5),
          Text(
            isAi
                ? (isArabic ? 'تحليل ذكي (AI)' : 'AI Analysis')
                : (isArabic ? 'نتيجة محلية' : 'Local Result'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Honest notice shown when the student has no approved/pending courses yet
/// and the tool offers catalog courses to try.
class NoRegisteredCoursesNotice extends StatelessWidget {
  final bool isArabic;

  const NoRegisteredCoursesNotice({super.key, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: Color(0xFFB45309),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isArabic
                  ? 'لا توجد مواد مسجلة/معتمدة بعد — اختر مقرراً من الكتالوج للتجربة'
                  : 'No registered/approved courses yet — pick a catalog course to try',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
