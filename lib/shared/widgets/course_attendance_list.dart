import 'package:flutter/material.dart';

class CourseAttendanceList extends StatelessWidget {
  const CourseAttendanceList({super.key, required this.rows, required this.ar});
  final List<Map<String, dynamic>> rows;
  final bool ar;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final row in rows) _course(row)],
    );
  }

  Widget _course(Map<String, dynamic> row) {
    final held = (row['held'] as num?)?.toInt() ?? 0;
    final attended = (row['attended'] as num?)?.toInt() ?? 0;
    final limit = (row['warning_at_absences'] as num?)?.toInt();
    final remaining = limit == null ? null : limit - (held - attended);
    final warning = remaining != null && remaining <= 1;
    final courseName = (row['course'] ?? '').toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              warning ? Icons.warning_amber : Icons.event_available,
              color: warning ? Colors.deepOrange : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    courseName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    ar
                        ? 'حضور $attended من $held محاضرة'
                        : 'Attended $attended of $held sessions',
                  ),
                  if (remaining != null)
                    Text(
                      remaining <= 0
                          ? (ar
                                ? 'بلغ حد إنذار الغياب'
                                : 'Absence warning threshold reached')
                          : (ar
                                ? 'الإنذار بعد $remaining غياب إضافي'
                                : (remaining == 1
                                      ? 'Warning after 1 more absence'
                                      : 'Warning after $remaining more absences')),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
