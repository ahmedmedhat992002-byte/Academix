import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../onboarding/data/academix_courses_catalog.dart';
import '../../../onboarding/presentation/cubit/academic_profile_cubit.dart';

class PrerequisiteGapDetectorModal extends StatelessWidget {
  final String currentCourseCode;
  final String currentCourseName;

  const PrerequisiteGapDetectorModal({
    super.key,
    this.currentCourseCode = '',
    this.currentCourseName = '',
  });

  static void show(
    BuildContext context, {
    String currentCourseCode = '',
    String currentCourseName = '',
  }) {
    final profile = context.read<AcademicProfileCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: profile,
        child: PrerequisiteGapDetectorModal(
          currentCourseCode: currentCourseCode,
          currentCourseName: currentCourseName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final profile = context.watch<AcademicProfileCubit>().state;
    final matches = AcademixCoursesCatalog.allCourses.where(
      (c) => c.code == currentCourseCode,
    );
    final course = matches.firstOrNull;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ar ? 'كاشف فجوة المتطلبات السابقة' : 'Prerequisite Gap Detector',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (course == null)
              Text(
                ar
                    ? 'اختر مادة من مقرراتك لعرض متطلباتها.'
                    : 'Choose a catalog course to inspect its prerequisites.',
              )
            else ...[
              Text('${course.code} • ${course.localizedName(ar)}'),
              const SizedBox(height: 12),
              if (course.prerequisites.isEmpty)
                Text(
                  ar
                      ? 'لا توجد متطلبات سابقة لهذا المقرر.'
                      : 'This course has no prerequisites.',
                ),
              ...course.prerequisites.map((code) {
                final required = AcademixCoursesCatalog.allCourses
                    .where((c) => c.code == code)
                    .firstOrNull;
                final passed = profile.hasPassed(code);
                final grade = profile.passedCoursesWithGrades[code];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    passed ? Icons.check_circle_outline : Icons.warning_amber,
                    color: passed ? Colors.teal : Colors.orange,
                  ),
                  title: Text('$code • ${required?.localizedName(ar) ?? code}'),
                  subtitle: Text(
                    passed
                        ? (ar ? 'تم الاجتياز ($grade)' : 'Passed ($grade)')
                        : (ar
                              ? 'لم يتم الاجتياز${grade == null ? '' : ' ($grade)'}'
                              : 'Not passed${grade == null ? '' : ' ($grade)'}'),
                  ),
                );
              }),
            ],
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(ar ? 'إغلاق' : 'Close'),
            ),
          ],
        ),
      ),
    );
  }
}
