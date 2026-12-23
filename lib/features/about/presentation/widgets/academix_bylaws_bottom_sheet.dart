import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/localization/app_localizations.dart';

class AcademixBylawsBottomSheet extends StatelessWidget {
  const AcademixBylawsBottomSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AcademixBylawsBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isArabic = s.isArabic;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusModal)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ListView(
            controller: scrollController,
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

              // Title
              Text(
                isArabic
                    ? 'دليل لائحة كلية الدراسات التجارية وإدارة الأعمال (Academix)'
                    : 'Faculty of Business & Management (Academix) Bylaws Guide',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primaryRoyalBlue),
              ),
              const SizedBox(height: 4),
              Text(
                isArabic
                    ? 'منصة أكادمكس (Academix) • نظام الساعات المعتمدة'
                    : 'Academix • Credit Hours System',
                style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // 1. Credit Hours Distribution (Page 22)
              _buildSectionTitle(isArabic ? '١. توزيع الساعات المعتمدة للتخرج' : '1. Graduation Credit Hours Distribution'),
              const SizedBox(height: 8),
              _buildDistributionCard(isArabic),
              const SizedBox(height: 16),

              // 2. Academic Departments
              _buildSectionTitle(isArabic ? '٢. الأقسام العلمية بالكلية' : '2. Academic Departments'),
              const SizedBox(height: 8),
              _buildDepartmentsCard(isArabic),
              const SizedBox(height: 16),

              // 3. Study & Registration Rules (Page 3 & 4)
              _buildSectionTitle(isArabic ? '٣. شروط وقواعد العبء الدراسي' : '3. Registration & Credit Load Rules'),
              const SizedBox(height: 8),
              _buildRegistrationRulesCard(isArabic),
              const SizedBox(height: 16),

              // 4. Grading System & GPA (نظام التقديرات وحساب المعدل التراكمي)
              _buildSectionTitle(isArabic ? '٤. نظام التقديرات وحساب المعدل التراكمي (GPA)' : '4. Grading Scale & GPA Calculation'),
              const SizedBox(height: 8),
              _buildGradingScaleCard(isArabic),
              const SizedBox(height: 16),

              // 5. Graduation Conditions & Procedures (شروط وإجراءات التخرج)
              _buildSectionTitle(isArabic ? '٥. شروط وإجراءات التخرج' : '5. Graduation Conditions & Procedures'),
              const SizedBox(height: 8),
              _buildGraduationRulesCard(isArabic),
              const SizedBox(height: 16),

              // 6. Organizational Structure (Page 1 & 2)
              _buildSectionTitle(isArabic ? '٦. الهيكل التنظيمي للجامعة والكلية' : '6. Organizational Structure'),
              const SizedBox(height: 8),
              _buildStructureCard(isArabic),
              const SizedBox(height: 24),

              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(s.close),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textMain),
    );
  }

  Widget _buildDistributionCard(bool isArabic) {
    final items = [
      {'title': isArabic ? 'المتطلبات العامة' : 'General Requirements', 'cr': '25 Cr', 'detail': isArabic ? '١٥ إجبارية + ١٠ اختيارية' : '15 Mandatory + 10 Elective'},
      {'title': isArabic ? 'متطلبات الكلية' : 'College Requirements', 'cr': '62 Cr', 'detail': isArabic ? '٥٦ إجبارية + ٦ اختيارية' : '56 Mandatory + 6 Elective'},
      {'title': isArabic ? 'متطلبات التخصص الرئيسي (BIS)' : 'Major Requirements (BIS)', 'cr': '36 Cr', 'detail': isArabic ? '٢٤ إجبارية + ١٢ اختيارية' : '24 Mandatory + 12 Elective'},
      {'title': isArabic ? 'متطلبات التخصص الفرعي' : 'Minor Requirements', 'cr': '15 Cr', 'detail': isArabic ? '٩ إجبارية + ٦ اختيارية' : '9 Mandatory + 6 Elective'},
      {'title': isArabic ? 'مقررات حرة واختيارية' : 'Free Electives', 'cr': '6 Cr', 'detail': isArabic ? '٦ ساعات يختارها الطالب' : '6 Free Elective Credits'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final it = items[i];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(it['title']!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      Text(it['detail']!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Text(
                    it['cr']!,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: AppColors.primaryRoyalBlue),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRegistrationRulesCard(bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRuleRow(
            icon: Icons.timelapse,
            title: isArabic ? 'العبء الدراسي الاعتيادي' : 'Standard Semester Load',
            text: isArabic
                ? 'يتراوح بين (٦ - ١٩) ساعة معتمدة في الفصل الدراسي الواحد (١٥ أسبوعاً).'
                : 'Ranges between 6 to 19 credit hours per regular semester (15 weeks minimum).',
          ),
          const SizedBox(height: 10),
          _buildRuleRow(
            icon: Icons.wb_sunny_outlined,
            title: isArabic ? 'الفصل الصيفي' : 'Summer Semester',
            text: isArabic
                ? 'حد أقصى ٩ ساعات معتمدة (أو ١١ ساعة في حالة التخرج)، بمدة لا تزيد عن ٨ أسابيع.'
                : 'Maximum 9 credit hours (or 11 hours for graduation cases) spanning up to 8 weeks.',
          ),
          const SizedBox(height: 10),
          _buildRuleRow(
            icon: Icons.school_outlined,
            title: isArabic ? 'استثناء التخرج' : 'Graduation Term Exception',
            text: isArabic
                ? 'يجوز لمقتضيات التخرج بموافقة مدير البرنامج تسجيل حتى ٢١ ساعة معتمدة في فصل التخرج.'
                : 'Graduating students may register up to 21 credit hours with Program Director approval.',
          ),
        ],
      ),
    );
  }

  Widget _buildRuleRow({required IconData icon, required String title, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF166534)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF166534))),
              const SizedBox(height: 2),
              Text(text, style: const TextStyle(fontSize: 11, color: Color(0xFF14532D), height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDepartmentsCard(bool isArabic) {
    final depts = [
      {'code': 'MIS', 'name': isArabic ? 'قسم إدارة نظم المعلومات (BIS)' : 'Management Information Systems (BIS)'},
      {'code': 'ECM', 'name': isArabic ? 'قسم التجارة الإلكترونية ونظم الأعمال' : 'E-Commerce & Business Systems'},
      {'code': 'MGT', 'name': isArabic ? 'قسم إدارة الأعمال' : 'Business Management'},
      {'code': 'MKT', 'name': isArabic ? 'قسم التسويق' : 'Marketing Department'},
      {'code': 'ACC', 'name': isArabic ? 'قسم المحاسبة' : 'Accounting Department'},
      {'code': 'FIN', 'name': isArabic ? 'قسم التمويل والاستثمار' : 'Finance & Investment'},
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: depts.map((d) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryRoyalBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    d['code']!,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: AppColors.primaryRoyalBlue),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    d['name']!,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMain),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGradingScaleCard(bool isArabic) {
    final grades = [
      {'grade': 'A+', 'percent': '90%+', 'pts': '4.0', 'standing': isArabic ? 'ممتاز مرتفع' : 'High Distinction'},
      {'grade': 'A', 'percent': '85% - <90%', 'pts': '3.7', 'standing': isArabic ? 'ممتاز' : 'Excellent'},
      {'grade': 'B+', 'percent': '80% - <85%', 'pts': '3.3', 'standing': isArabic ? 'جيد جداً مرتفع' : 'Very Good High'},
      {'grade': 'B', 'percent': '75% - <80%', 'pts': '3.0', 'standing': isArabic ? 'جيد جداً' : 'Very Good'},
      {'grade': 'C+', 'percent': '70% - <75%', 'pts': '2.7', 'standing': isArabic ? 'جيد مرتفع' : 'Good High'},
      {'grade': 'C', 'percent': '65% - <70%', 'pts': '2.4', 'standing': isArabic ? 'جيد' : 'Good'},
      {'grade': 'D+', 'percent': '60% - <65%', 'pts': '2.2', 'standing': isArabic ? 'مقبول مرتفع' : 'Pass High'},
      {'grade': 'D', 'percent': '50% - <60%', 'pts': '2.0', 'standing': isArabic ? 'مقبول' : 'Pass'},
      {'grade': 'F', 'percent': '< 50%', 'pts': '0.0', 'standing': isArabic ? 'راسب' : 'Fail'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF1E3A8A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text(isArabic ? 'التقدير' : 'Grade', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
                Expanded(flex: 3, child: Text(isArabic ? 'النسبة' : 'Percent', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
                Expanded(flex: 2, child: Text(isArabic ? 'النقاط' : 'Points', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
                Expanded(flex: 3, child: Text(isArabic ? 'الوصف' : 'Standing', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
              ],
            ),
          ),
          ...grades.map((g) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.borderSubtle.withValues(alpha: 0.5))),
              ),
              child: Row(
                children: [
                  Expanded(flex: 2, child: Text(g['grade']!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5))),
                  Expanded(flex: 3, child: Text(g['percent']!, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted))),
                  Expanded(flex: 2, child: Text(g['pts']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.primaryRoyalBlue))),
                  Expanded(flex: 3, child: Text(g['standing']!, style: const TextStyle(fontSize: 10.5))),
                ],
              ),
            );
          }),
          Container(
            padding: const EdgeInsets.all(10),
            color: AppColors.scaffoldBackground,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? 'قاعدة التقدير التراكمي العام للتخرج:' : 'Graduation Cumulative Standing Rubric:',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textMain),
                ),
                const SizedBox(height: 4),
                Text(
                  isArabic
                      ? '• ممتاز: ٣.٦ فأكثر | جيد جداً: ٣.٠ - أقل من ٣.٦\n• جيد: ٢.٥ - أقل من ٣.٠ | مقبول: ٢.٠ - أقل من ٢.٥\n• ضعيف (إنذار): ١.٥ - أقل من ٢.٠ | ضعيف جداً: أقل من ١.٥'
                      : '• Excellent: 3.6+ | Very Good: 3.0 - <3.6\n• Good: 2.5 - <3.0 | Pass: 2.0 - <2.5\n• Weak (Warning): 1.5 - <2.0 | Very Weak: <1.5',
                  style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGraduationRulesCard(bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildGradRuleBullet(
            isArabic
                ? 'أن يجتاز الطالب كافة الساعات المعتمدة المقررة للتخرج لكل تخصص.'
                : 'Student must pass all designated credit hours required for graduation.',
          ),
          _buildGradRuleBullet(
            isArabic
                ? 'ألا يقل المعدل التراكمي العام (CGPA) عن نقطتين (2.00 - تقدير مقبول).'
                : 'Cumulative GPA must not be less than 2.00 (Pass).',
          ),
          _buildGradRuleBullet(
            isArabic
                ? 'ألا يقل متوسط المعدل في مقررات التخصص الرئيسي عن نقطتين (2.00).'
                : 'Major course average must not be less than 2.00.',
          ),
          _buildGradRuleBullet(
            isArabic
                ? 'للطلبة المحولين: اشتراط اجتياز ٥٠٪ على الأقل من الساعات المعتمدة للتخرج بالجامعة.'
                : 'Transfer students must earn at least 50% of graduation credits at Academix.',
          ),
          _buildGradRuleBullet(
            isArabic
                ? 'تعيين مرشد أكاديمي لكل طالب لمتابعة التسجيل والإضافة والانسحاب وخطته الدراسية.'
                : 'An academic advisor is assigned to each student to supervise registration and plans.',
          ),
        ],
      ),
    );
  }

  Widget _buildGradRuleBullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 14, color: AppColors.primaryRoyalBlue),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 11, color: Color(0xFF1E3A8A), height: 1.35))),
        ],
      ),
    );
  }

  Widget _buildStructureCard(bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic ? 'مجلس الكلية والقيادات الأكاديمية:' : 'College Council & Academic Leadership:',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMain),
          ),
          const SizedBox(height: 6),
          _buildBullet(isArabic ? 'عميد كلية الدراسات التجارية وإدارة الأعمال' : 'Dean of the Faculty of Business Studies'),
          _buildBullet(isArabic ? 'نائب رئيس الجامعة للشؤون الأكاديمية' : 'Vice President for Academic Affairs'),
          _buildBullet(isArabic ? 'مدير برنامج نظم معلومات الأعمال (BIS)' : 'Business Information Systems (BIS) Program Director'),
          _buildBullet(isArabic ? 'لجنة الدعم والإرشاد الأكاديمي' : 'Academic Advising & Student Support Committee'),
          _buildBullet(isArabic ? 'وحدة ضمان الجودة والاعتماد' : 'Quality Assurance & Accreditation Unit'),
          _buildBullet(isArabic ? 'لجنة إعداد الجداول وشؤون التعليم والطلاب' : 'Timetable & Student Affairs Committee'),
        ],
      ),
    );
  }

  Widget _buildBullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: AppColors.primaryRoyalBlue, fontWeight: FontWeight.bold)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted))),
        ],
      ),
    );
  }
}

