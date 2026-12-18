import 'package:flutter/material.dart';
import '../../../../core/registration/registration_policy.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';
import '../../degree_plan.dart';

class GraduationPlanner extends StatefulWidget {
  const GraduationPlanner({super.key, required this.profile});
  final AcademicProfileState profile;
  @override
  State<GraduationPlanner> createState() => _GraduationPlannerState();
}

class _GraduationPlannerState extends State<GraduationPlanner> {
  late final data = DegreePlan(widget.profile);
  late final plans = List.generate(
    2,
    (_) => {...widget.profile.currentTermCourseCodes},
  );
  int active = 0;
  String search = '';
  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final labels = ar
        ? [
            'عام إجباري',
            'عام اختياري',
            'كلية إجباري',
            'كلية اختياري',
            'تخصص رئيسي إجباري',
            'رئيسي اختياري',
            'تخصص فرعي إجباري',
            'فرعي اختياري',
            'اختياري حر',
          ]
        : [
            'General core',
            'General electives',
            'Faculty core',
            'Faculty electives',
            'Major core',
            'Major electives',
            'Minor core',
            'Minor electives',
            'Free electives',
          ];
    final passed = data.passed;
    final earned = data.earned(passed);
    final sorted =
        data.courses.values
            .where(
              (c) =>
                  !passed.contains(c.code) &&
                  '${c.code} ${c.nameAr} ${c.nameEn}'.toLowerCase().contains(
                    search.toLowerCase(),
                  ),
            )
            .toList()
          ..sort((a, b) => a.code.compareTo(b.code));
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'خطة التخرج' : 'Graduation planner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            ar
                ? 'متبقي ${widget.profile.remainingCreditHours} من ${RegistrationPolicy.graduationCreditHours} ساعة'
                : '${widget.profile.remainingCreditHours} of ${RegistrationPolicy.graduationCreditHours} credits remaining',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            ar
                ? 'تقدير حسب درجاتك المدخلة والتخصصين المختارين. المرشد يراجع معادلة المواد المشتركة.'
                : 'Estimate based on your grades, major and minor. Confirm shared course allocations with your advisor.',
          ),
          for (var i = 0; i < labels.length; i++)
            ExpansionTile(
              title: Text(labels[i]),
              trailing: Text('${earned[i]} / ${DegreePlan.targets[i]}'),
              children: [
                for (final c in data.courses.values.where(
                  (c) => data.group(c) == i,
                ))
                  ListTile(
                    dense: true,
                    leading: Icon(
                      passed.contains(c.code)
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                    ),
                    title: Text(c.localizedName(ar)),
                    subtitle: Text(c.code),
                    trailing: Text('${c.credits}'),
                  ),
              ],
            ),
          const Divider(),
          Text(
            ar ? 'قارن خطتين للترم' : 'Compare term plans',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            ar
                ? 'المقارنة بافتراض النجاح في المواد المتاحة. التعديل هنا للتخطيط فقط.'
                : 'Assumes passing eligible selections. Edits here are for planning.',
          ),
          for (var i = 0; i < 2; i++) _summary(i, ar),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(ar ? 'تعديل أ' : 'Edit A')),
              ButtonSegment(value: 1, label: Text(ar ? 'تعديل ب' : 'Edit B')),
            ],
            selected: {active},
            onSelectionChanged: (v) => setState(() => active = v.first),
          ),
          TextField(
            decoration: InputDecoration(
              labelText: ar
                  ? 'ابحث باسم المادة أو الكود'
                  : 'Search course or code',
            ),
            onChanged: (v) => setState(() => search = v),
          ),
          for (final c in sorted)
            CheckboxListTile(
              value: plans[active].contains(c.code),
              title: Text(c.localizedName(ar)),
              subtitle: Text(
                [
                  c.code,
                  ...c.prerequisites
                      .where((p) => !passed.contains(p))
                      .map((p) => ar ? 'مطلوب $p' : 'Requires $p'),
                ].join(' • '),
              ),
              onChanged:
                  data.available(c, passed) || plans[active].contains(c.code)
                  ? (v) => setState(() {
                      if (v == true) {
                        plans[active].add(c.code);
                      } else {
                        plans[active].remove(c.code);
                      }
                    })
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _summary(int i, bool ar) {
    final selected = plans[i];
    final eligible = selected
        .where(
          (code) =>
              data.courses[code] != null &&
              data.available(data.courses[code]!, data.passed),
        )
        .toSet();
    final hours = eligible.fold<int>(
      0,
      (sum, code) => sum + (data.courses[code]?.credits ?? 0),
    );
    final remaining = data.remaining({...data.passed, ...eligible});
    final unlocked = data.unlocks(eligible);
    final name = i == 0 ? (ar ? 'أ' : 'A') : (ar ? 'ب' : 'B');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ar
                  ? 'الخطة $name  ·  $hours ساعة متاحة'
                  : 'Plan $name  ·  $hours eligible credits',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              ar
                  ? 'بعد النجاح يتبقى $remaining ساعة'
                  : 'After passing: $remaining credits remaining',
            ),
            if (unlocked.isNotEmpty)
              Text(
                (ar ? 'مواد تتفتح بعدها: ' : 'Newly available: ') +
                    unlocked.join('، '),
              ),
            if (hours > widget.profile.regularLimit)
              Text(
                ar ? 'العبء يتجاوز الحد الاعتيادي' : 'Above normal term load',
              ),
            if (selected.length > eligible.length)
              Text(
                ar
                    ? 'استُبعدت مواد مسجلة سابقًا أو لم تستوفِ متطلباتها'
                    : 'Previously passed or ineligible selections excluded',
              ),
          ],
        ),
      ),
    );
  }
}
