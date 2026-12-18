import 'package:flutter/material.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/university_database_service.dart';

class StudentWarningForm extends StatefulWidget {
  const StudentWarningForm({
    super.key,
    required this.owner,
    required this.course,
    required this.warning,
    required this.marks,
    this.mark,
  });
  final String owner, course;
  final bool warning;
  final List<Map<String, dynamic>> marks;
  final Map<String, dynamic>? mark;
  @override
  State<StudentWarningForm> createState() => _StudentWarningFormState();
}

class _StudentWarningFormState extends State<StudentWarningForm> {
  final _form = GlobalKey<FormState>();
  late String _title = widget.mark?['title'] ?? '';
  late String _score = widget.mark?['score']?.toString() ?? '';
  late String _max = widget.mark?['max_score']?.toString() ?? '';
  String _message = '';
  final _selected = <String>{};
  bool _saving = false;
  String? _error;

  num? _number(String value) {
    var normalized = value.trim().replaceAll('٫', '.');
    for (var i = 0; i < 10; i++) {
      normalized = normalized.replaceAll(
        String.fromCharCode(0x660 + i),
        i.toString(),
      );
    }
    final n = num.tryParse(normalized);
    return n != null && n.isFinite ? n : null;
  }

  Future<void> _save(bool ar) async {
    if (_saving || !_form.currentState!.validate()) return;
    if (widget.warning &&
        !widget.marks.any(
          (m) => _selected.contains(m['id']) && m['score'] < m['max_score'],
        )) {
      setState(
        () => _error = ar
            ? 'اختَر تقييمًا درجته أقل من الدرجة الكاملة'
            : 'Select a recorded assessment below full marks',
      );
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      if (!SupabaseConfig.demo && SupabaseConfig.client != null) {
        final client = SupabaseConfig.client!;
        try {
          if (widget.warning) {
            await client.rpc(
              'send_course_warning',
              params: {
                'p_owner': widget.owner,
                'p_course': widget.course,
                'p_message': _message.trim(),
                'p_assessment_ids': _selected.toList(),
              },
            );
          } else {
            await client.rpc(
              'save_course_assessment',
              params: {
                'p_owner': widget.owner,
                'p_course': widget.course,
                'p_title': _title.trim(),
                'p_score': _number(_score),
                'p_max_score': _number(_max),
              },
            );
          }
        } catch (error, stack) {
          AppLogger.warning('assessment.sync', error, stack);
        }
      }

      // Always persist in database service as well so it's instantly reflected
      if (widget.warning) {
        final selectedMarks = widget.marks.where((m) => _selected.contains(m['id'])).toList();
        await UniversityDatabaseService.instance.sendStudentWarning(
          studentIdOrOwner: widget.owner,
          course: widget.course,
          message: _message.trim(),
          evidence: selectedMarks,
          assessmentIds: _selected.toList(),
        );
      } else {
        await UniversityDatabaseService.instance.saveCourseAssessment(
          studentIdOrOwner: widget.owner,
          course: widget.course,
          title: _title.trim(),
          score: _number(_score) ?? 0,
          maxScore: _number(_max) ?? 20,
        );
      }
    } catch (error, stack) {
      AppLogger.error('assessment.save', error, stack);
      if (mounted) {
        setState(() {
          _error = ar
              ? 'تعذّر الحفظ. تحقّق من الاتصال والتسجيل الحالي للمادة ثم أعد المحاولة.'
              : 'Could not save. Check the connection and current course registration, then retry.';
          _saving = false;
        });
      }
      return;
    }
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          '${widget.course} • ${widget.warning ? (ar ? 'إنذار أكاديمي' : 'Academic warning') : (ar ? 'درجة تقييم' : 'Assessment score')}',
        ),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.warning) ...[
                Text(
                  ar
                      ? 'اختر الدرجات التي سيشاهدها الطالب مع الإنذار'
                      : 'Select the scores to include with the warning',
                ),
                for (final m in widget.marks)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(m['title']),
                    subtitle: Text('${m['score']} / ${m['max_score']}'),
                    value: _selected.contains(m['id']),
                    onChanged: _saving
                        ? null
                        : (v) => setState(() {
                            if (v == true) {
                              _selected.add(m['id']);
                            } else {
                              _selected.remove(m['id']);
                            }
                          }),
                  ),
                TextFormField(
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 2000,
                  decoration: InputDecoration(
                    labelText: ar ? 'رسالة للطالب' : 'Message to the student',
                  ),
                  onChanged: (v) => _message = v,
                  validator: (v) => (v?.trim().isEmpty ?? true)
                      ? (ar ? 'اكتب رسالة' : 'Enter a message')
                      : null,
                ),
              ] else ...[
                TextFormField(
                  initialValue: _title,
                  enabled: !_saving && widget.mark == null,
                  maxLength: 160,
                  decoration: InputDecoration(
                    labelText: ar ? 'اسم التقييم' : 'Assessment title',
                    hintText: ar
                        ? 'مثال: ميدتيرم أو كويز ١'
                        : 'e.g. Midterm or Quiz 1',
                  ),
                  onChanged: (v) => _title = v,
                  validator: (v) => (v?.trim().isEmpty ?? true)
                      ? (ar ? 'أدخل اسم التقييم' : 'Enter an assessment title')
                      : null,
                ),
                TextFormField(
                  initialValue: _score,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: ar ? 'درجة الطالب' : 'Earned score',
                  ),
                  onChanged: (v) => _score = v,
                  validator: (v) {
                    final n = _number(v ?? '');
                    return n == null ||
                            n < 0 ||
                            (_number(_max) != null && n > _number(_max)!)
                        ? (ar
                              ? 'أدخل درجة بين صفر والدرجة الكاملة'
                              : 'Enter a score between zero and the maximum')
                        : null;
                  },
                ),
                TextFormField(
                  initialValue: _max,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: ar ? 'الدرجة الكاملة' : 'Maximum score',
                  ),
                  onChanged: (v) => _max = v,
                  validator: (v) => (_number(v ?? '') ?? 0) <= 0
                      ? (ar
                            ? 'الدرجة الكاملة يجب أن تكون أكبر من صفر'
                            : 'Maximum must be greater than zero')
                      : null,
                ),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : () => _save(ar),
            child: Text(
              widget.warning ? (ar ? 'إرسال' : 'Send') : (ar ? 'حفظ' : 'Save'),
            ),
          ),
        ],
      ),
    );
  }
}
