import 'package:flutter/material.dart';
import '../../../../core/config/supabase_config.dart';

class StudyGenerator extends StatefulWidget {
  const StudyGenerator({super.key, required this.quiz});
  final bool quiz;
  @override
  State<StudyGenerator> createState() => _StudyGeneratorState();
}

class _StudyGeneratorState extends State<StudyGenerator> {
  final input = TextEditingController();
  String output = '';
  bool busy = false;

  @override
  void dispose() { input.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(20,20,20,20+MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,children:[
        TextField(controller: input, minLines: 3,maxLines: 8,maxLength: 16000,
          decoration: InputDecoration(labelText: widget.quiz ? (ar?'نص المحاضرة':'Lecture text') : (ar?'تفاصيل التكليف':'Assignment brief'))),
        FilledButton(onPressed: busy ? null : () async {
          final source = input.text.trim();
          if (source.length<20) {setState(()=>output=ar?'أدخل ٢٠ حرفًا على الأقل':'Enter at least 20 characters');return;}
          setState(() {busy=true;output='';});
          try {
            final client = SupabaseConfig.client;
            if (client == null) {
              if (mounted) setState(() => output = ar ? 'يرجى الاتصال بالخادم أولاً لتشغيل الذكاء الاصطناعي.' : 'Please connect to server first.');
              return;
            }
            final response = await client.functions.invoke('study-assistant', body: {'source': source, 'mode': widget.quiz ? 'quiz' : 'plan', 'language': ar ? 'ar' : 'en'});
            if (mounted) setState(() => output = (response.data?['output'] ?? '').toString());
          } catch (_) {
            if(mounted) setState(()=>output=ar?'تعذّر التوليد. تحقق من اتصالك وإعداد مزود الخدمة.':'Generation failed. Check connectivity and provider configuration.');
          } finally {if(mounted) setState(()=>busy=false);}
        }, child: Text(busy ? '…' : (ar?'توليد':'Generate'))),
        SelectableText(output),
      ]))));
  }
}
