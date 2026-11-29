import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo;

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});
  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final ctl = TextEditingController();
  List<String> emails = [];
  String msg = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() => emails = [
            'mohamedhamda070@gmail.com',
            'ahmed.ali@gmail.com',
            'sara.m@gmail.com',
          ]);
      return;
    }
    try {
      final r = await Supabase.instance.client.rpc('admin_list_emails') as List;
      setState(() => emails = [for (final x in r) x['email'] as String]);
    } catch (_) {
      setState(() => msg = 'مقدرناش نحمل القايمة');
    }
  }

  Future<void> _add() async {
    final e = ctl.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      setState(() => msg = 'الإيميل مش مظبوط');
      return;
    }
    if (demo) {
      setState(() {
        emails.add(e);
        ctl.clear();
        msg = 'اتضاف ✅';
      });
      return;
    }
    setState(() => busy = true);
    try {
      await Supabase.instance.client.rpc('admin_allow_email', params: {'p_email': e});
      ctl.clear();
      msg = 'اتضاف ✅';
      await _load();
    } catch (_) {
      msg = 'حصل خطأ. جرب تاني.';
    }
    setState(() => busy = false);
  }

  Future<void> _remove(String e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تشيل الإيميل ده؟'),
        content: Text('$e\nمش هيعرف يدخل تاني.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لأ')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('شيله')),
        ],
      ),
    );
    if (ok != true || demo) return;
    try {
      await Supabase.instance.client.rpc('admin_remove_email', params: {'p_email': e});
      msg = 'اتشال';
    } catch (_) {
      msg = 'مينفعش تشيل صاحب التطبيق';
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأعضاء المسموحين')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('اكتب إيميل جوجل بتاع الشخص واضغط إضافة. بعدها يقدر يدخل التطبيق.',
            style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 12),
        TextField(
          controller: ctl,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            hintText: 'name@gmail.com',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: busy ? null : _add,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: const Text('إضافة', style: TextStyle(fontSize: 17)),
        ),
        if (msg.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(msg, textAlign: TextAlign.center)),
        const SizedBox(height: 18),
        Text('المسموح لهم (${emails.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        for (final e in emails)
          Card(
            child: ListTile(
              title: Text(e, textDirection: TextDirection.ltr, textAlign: TextAlign.right),
              trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => _remove(e)),
            ),
          ),
      ]),
    );
  }
}
