import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/utils/friendly_error.dart';

class SharedNoteFiles extends StatefulWidget {
  const SharedNoteFiles({super.key});
  @override
  State<SharedNoteFiles> createState() => _SharedNoteFilesState();
}

class _SharedNoteFilesState extends State<SharedNoteFiles> {
  final title = TextEditingController(), course = TextEditingController();
  late Future<List<Map<String, dynamic>>> rows;
  bool busy = false;

  void refresh() {
    final client = SupabaseConfig.client;
    if (client != null) {
      rows = client
          .from('course_notes')
          .select('id,title,course,note_votes(voter)')
          .order('created_at', ascending: false)
          .limit(100);
    } else {
      rows = Future.value(<Map<String, dynamic>>[]);
    }
  }

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    course.dispose();
    title.dispose();
    super.dispose();
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) setState(refresh);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final client = SupabaseConfig.client;
    return Column(
      children: [
        TextField(controller: course, maxLength: 20, decoration: InputDecoration(labelText: ar ? 'كود المقرر' : 'Course code')),
        TextField(controller: title, maxLength: 180, decoration: InputDecoration(labelText: ar ? 'عنوان المذكرة' : 'Note title')),
        FilledButton(
          onPressed: busy
              ? null
              : () => perform(() async {
                    if (client == null) throw FormatException(ar ? 'غير متصل بالخادم' : 'Not connected to server');
                    if (course.text.trim().isEmpty || title.text.trim().isEmpty) {
                      throw FormatException(ar ? 'أدخل المقرر والعنوان' : 'Enter course and title');
                    }
                    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
                    if (files.isEmpty) return;
                    final file = files.first;
                    final bytes = await file.xFile.readAsBytes();
                    if (bytes.length > 4194304 || bytes.length < 5 || ascii.decode(bytes.take(5).toList(), allowInvalid: true) != '%PDF-') {
                      throw FormatException(ar ? 'اختر PDF حتى ٤ ميجابايت' : 'Select a PDF up to 4 MB');
                    }
                    await client.from('course_notes').insert({
                      'course': course.text.trim(),
                      'title': title.text.trim(),
                      'content': base64Encode(bytes),
                    });
                    title.clear();
                  }),
          child: Text(ar ? 'مشاركة ملف PDF' : 'Share PDF'),
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: rows,
          builder: (context, snapshot) {
            if (snapshot.hasError) return TextButton(onPressed: () => setState(refresh), child: Text(ar ? 'إعادة تحميل المكتبة' : 'Reload library'));
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final data = snapshot.data ?? [];
            if (data.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Text(ar ? 'لا توجد مذكرات مشتركة بعد' : 'No shared notes yet'),
              );
            }
            return Column(
              children: [
                for (final row in data)
                  ListTile(
                    title: Text(row['title']?.toString() ?? ''),
                    subtitle: Text(row['course']?.toString() ?? ''),
                    leading: IconButton(
                      icon: const Icon(Icons.picture_as_pdf),
                      onPressed: () => perform(() async {
                        if (client != null) {
                          final file = await client.from('course_notes').select('content').eq('id', row['id']).single();
                          await Printing.sharePdf(bytes: base64Decode(file['content']), filename: 'study-note.pdf');
                        }
                      }),
                    ),
                    trailing: TextButton.icon(
                      icon: const Icon(Icons.thumb_up_outlined),
                      label: Text(((row['note_votes'] as List?)?.length ?? 0).toString()),
                      onPressed: () => perform(() async {
                        final uid = client?.auth.currentUser?.id;
                        if (client != null && uid != null) {
                          final votes = (row['note_votes'] as List?) ?? [];
                          if (votes.any((v) => v['voter'] == uid)) {
                            await client.from('note_votes').delete().eq('note', row['id']).eq('voter', uid);
                          } else {
                            await client.from('note_votes').insert({'note': row['id']});
                          }
                        }
                      }),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
