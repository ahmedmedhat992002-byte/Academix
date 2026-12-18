import '../models/timetable_slot.dart';

class TimetableConflict {
  const TimetableConflict(this.first, this.second);
  final TimetableSlot first;
  final TimetableSlot second;

  String describe({required bool arabic}) => arabic
      ? '${first.courseCode} (${first.startTime}-${first.endTime}) يتعارض مع '
            '${second.courseCode} (${second.startTime}-${second.endTime}) يوم ${first.dayNameAr}'
      : '${first.courseCode} (${first.startTime}-${first.endTime}) overlaps '
            '${second.courseCode} (${second.startTime}-${second.endTime}) on ${first.dayNameEn}';
}

/// Pure timetable checks shared by the student view, the manager view and
/// CSV import preview. Only published slots are considered; nothing here
/// invents a time for a course that has no published slot.
abstract final class TimetableConflicts {
  static int? minutesOf(String value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (h > 23 || m > 59) return null;
    return h * 60 + m;
  }

  static bool overlaps(TimetableSlot a, TimetableSlot b) {
    if (a.dayIndex != b.dayIndex) return false;
    final aStart = minutesOf(a.startTime);
    final aEnd = minutesOf(a.endTime);
    final bStart = minutesOf(b.startTime);
    final bEnd = minutesOf(b.endTime);
    if (aStart == null || aEnd == null || bStart == null || bEnd == null) {
      return false;
    }
    // Back-to-back sessions (end == next start) are not a conflict.
    return aStart < bEnd && bStart < aEnd;
  }

  static List<TimetableConflict> find(List<TimetableSlot> slots) {
    final sorted = [...slots]
      ..sort((a, b) {
        if (a.dayIndex != b.dayIndex) return a.dayIndex.compareTo(b.dayIndex);
        return a.startTime.compareTo(b.startTime);
      });
    final conflicts = <TimetableConflict>[];
    for (var i = 0; i < sorted.length; i++) {
      for (var j = i + 1; j < sorted.length; j++) {
        if (sorted[j].dayIndex != sorted[i].dayIndex) break;
        if (overlaps(sorted[i], sorted[j])) {
          conflicts.add(TimetableConflict(sorted[i], sorted[j]));
        }
      }
    }
    return conflicts;
  }

  /// Registered courses that have no published slot yet.
  static List<String> missingCourses(
    Iterable<String> registeredCourseCodes,
    List<TimetableSlot> publishedSlots,
  ) {
    final published = publishedSlots.map((s) => s.courseCode).toSet();
    return registeredCourseCodes
        .where((code) => !published.contains(code))
        .toList()
      ..sort();
  }

  /// Published slots for exactly the registered courses (no fallbacks).
  static List<TimetableSlot> forRegisteredCourses(
    Iterable<String> registeredCourseCodes,
    List<TimetableSlot> publishedSlots,
  ) {
    final registered = registeredCourseCodes.toSet();
    return publishedSlots
        .where((s) => registered.contains(s.courseCode))
        .toList()
      ..sort((a, b) {
        if (a.dayIndex != b.dayIndex) return a.dayIndex.compareTo(b.dayIndex);
        return a.startTime.compareTo(b.startTime);
      });
  }
}
