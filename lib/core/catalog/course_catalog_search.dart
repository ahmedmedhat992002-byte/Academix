import '../../features/onboarding/data/models/academic_course.dart';

/// Pure search/filter over the course catalog, shared by Admin and tests.
abstract final class CourseCatalogSearch {
  static String _normalise(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[\s\-_]+'), '').trim();

  static List<AcademicCourse> filter(
    List<AcademicCourse> courses, {
    String query = '',
    String? department,
    String? category,
    int? yearLevel,
    int? semester,
    bool? mandatoryOnly,
  }) {
    final q = _normalise(query);
    return courses.where((course) {
      if (department != null &&
          department.isNotEmpty &&
          course.department != department) {
        return false;
      }
      if (category != null &&
          category.isNotEmpty &&
          course.category != category) {
        return false;
      }
      if (yearLevel != null && course.yearLevel != yearLevel) return false;
      if (semester != null && course.semester != semester) return false;
      if (mandatoryOnly == true && !course.isMandatory) return false;
      if (q.isEmpty) return true;
      return _normalise(course.code).contains(q) ||
          _normalise(course.nameEn).contains(q) ||
          _normalise(course.nameAr).contains(q) ||
          _normalise(course.department).contains(q) ||
          _normalise(course.category).contains(q) ||
          course.prerequisites.any((p) => _normalise(p).contains(q));
    }).toList();
  }

  static List<String> departments(List<AcademicCourse> courses) =>
      courses.map((c) => c.department).toSet().toList()..sort();

  static List<String> categories(List<AcademicCourse> courses) =>
      courses.map((c) => c.category).toSet().toList()..sort();
}
