import 'package:flutter/material.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/utils/friendly_error.dart';

class StudyInvites extends StatefulWidget {
  const StudyInvites({super.key});
  @override
  State<StudyInvites> createState() => _StudyInvitesState();
}

class _StudyInvitesState extends State<StudyInvites> {
  final email = TextEditingController();
  late Future<List<Map<String, dynamic>>> items;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() {
    final client = SupabaseConfig.client;
    if (client != null) {
      items = client.from('study_invites').select();
    } else {
      items = Future.value(<Map<String, dynamic>>[]);
    }
  }

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) setState(refresh);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final client = SupabaseConfig.client;
    return Column(
      children: [
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: ar ? 'بريد زميل المذاكرة' : 'Study partner email'),
        ),
        Row(
          children: [
            TextButton(
              onPressed: () => run(() async {
                if (client != null) {
                  await client.rpc('invite_classmate', params: {'address': email.text.trim()});
                  email.clear();
                }
              }),
              child: Text(ar ? 'إرسال دعوة' : 'Send invitation'),
            ),
            IconButton(onPressed: () => setState(refresh), icon: const Icon(Icons.refresh)),
          ],
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: items,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text(ar ? 'تعذر تحميل الدعوات' : 'Could not load invitations');
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final data = snapshot.data ?? [];
            if (data.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Text(ar ? 'لا توجد دعوات حالياً' : 'No invitations currently'),
              );
            }
            return Column(
              children: data.map((row) {
                final sent = row['sender'] == client?.auth.currentUser?.id;
                return ListTile(
                  title: Text((sent ? row['recipient_email'] : row['sender_email']).toString()),
                  subtitle: Text(row['state'].toString()),
                  trailing: sent
                      ? IconButton(
                          icon: const Icon(Icons.cancel),
                          onPressed: () => run(() async {
                            if (client != null) {
                              await client.from('study_invites').delete().eq('id', row['id']);
                            }
                          }),
                        )
                      : row['state'] == 'pending'
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final state in ['accepted', 'declined'])
                                  IconButton(
                                    icon: Icon(state == 'accepted' ? Icons.check : Icons.close),
                                    onPressed: () => run(() async {
                                      if (client != null) {
                                        await client.from('study_invites').update({'state': state}).eq('id', row['id']);
                                      }
                                    }),
                                  ),
                              ],
                            )
                          : null,
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
