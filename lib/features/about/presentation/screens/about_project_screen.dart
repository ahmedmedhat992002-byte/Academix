import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../shared/widgets/acadmix_logo.dart';
import '../widgets/eelu_bylaws_bottom_sheet.dart';

class AboutUsProjectScreen extends StatelessWidget {
  const AboutUsProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.scaffoldBackground,
        elevation: 0,
        title: Text(
          s.tabAbout,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textMain,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.screenMarginHorizontal,
          vertical: 8.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hero Card (Navy Blue Banner)
            _buildHeroCard(s),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: Text(
                s.isArabic
                    ? 'الهيكل التنظيمي للجامعة والكلية'
                    : 'University and faculty structure',
              ),
              onTap: () async {
                try {
                  final file = await rootBundle.load(
                    'assets/university_structure.pdf',
                  );
                  await Printing.sharePdf(
                    bytes: file.buffer.asUint8List(
                      file.offsetInBytes,
                      file.lengthInBytes,
                    ),
                    filename: 'university_structure.pdf',
                  );
                } catch (_) {
                  if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          s.isArabic
                              ? 'تعذّر فتح الملف'
                              : 'Could not open the PDF',
                        ),
                      ),
                    );
                }
              },
            ),
            const SizedBox(height: 18),

            // 2. Academic Supervision
            Text(
              s.academicSupervision,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 8),
            _buildSupervisorCard(s),
            const SizedBox(height: 18),

            // 3. Project Development Team
            Text(
              s.projectDevTeam,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 8),
            _buildTeamList(s),
            const SizedBox(height: 20),

            // 4. CTAs: View Bylaws Guide, GitHub, Contact Committee
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => EeluBylawsBottomSheet.show(context),
                icon: const Icon(
                  Icons.menu_book_outlined,
                  size: 18,
                  color: Colors.white,
                ),
                label: Text(
                  s.viewBylawsGuide,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryRoyalBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCard(AppStrings s) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.idCardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        boxShadow: const [
          BoxShadow(
            color: Color(0x280F255C),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo Mark
          const AcadmixLogo(size: 48, showText: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x2260A5FA),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusPill,
                    ),
                  ),
                  child: Text(
                    s.gradProjectYear,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF93C5FD),
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.projectFullName,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.bisDeptName,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFCBD5E1),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupervisorCard(AppStrings s) => Card(
    child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.school_outlined)),
      title: const Text('Dr. Ganna'),
      subtitle: Text(s.isArabic ? 'المشرفة على المشروع' : 'Project supervisor'),
    ),
  );

  static const team = [
    ('Hossam eldin khaled', 'Flutter development', 'تطوير تطبيق Flutter'),
    ('Mostafa Sayed', 'Academic analytics', 'تحليل البيانات الأكاديمية'),
    (
      'Salma Ebrahim',
      'User experience and interface design',
      'تصميم الواجهات وتجربة المستخدم',
    ),
    (
      'Ahmed Mahmoud',
      'Database and access control',
      'قواعد البيانات وصلاحيات الوصول',
    ),
    (
      'Esraa Ramadan',
      'Registration and degree requirements',
      'التسجيل ومتطلبات التخرج',
    ),
    ('Ganna ahmed', 'Academic advising workflows', 'مسارات الإرشاد الأكاديمي'),
    (
      'Olga Gerges',
      'Quality assurance and testing',
      'ضمان الجودة واختبار التطبيق',
    ),
    (
      'Abdelrhman omar',
      'Integration and release builds',
      'تكامل النظام وإعداد الإصدارات',
    ),
    (
      'Lamar Hesham',
      'Cloud and infrastructure',
      'البنية التحتية والخدمات السحابية',
    ),
  ];

  Widget _buildTeamList(AppStrings s) => Card(
    child: Column(
      children: [
        for (final member in team) ...[
          if (member != team.first) const Divider(height: 1, indent: 72),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryRoyalBlue.withValues(
                alpha: 0.09,
              ),
              child: Text(
                (member.$1[0] + member.$1.split(' ').last[0]).toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primaryRoyalBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(member.$1),
            subtitle: Text(s.isArabic ? member.$3 : member.$2),
          ),
        ],
      ],
    ),
  );
}
