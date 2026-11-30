import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'badges.dart';
import 'main.dart' show demo, gold, card;
import 'social.dart' show openProfile;
import 'vipframe.dart';

/// وكالة الشحن: users the owner tagged as "وكيل شحن", with their ID and contact.
class AgentsScreen extends StatefulWidget {
  const AgentsScreen({super.key});
  @override
  State<AgentsScreen> createState() => _AgentsScreenState();
}

class _AgentsScreenState extends State<AgentsScreen> {
  List<Map> all = [];
  bool loading = true;
  final q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        all = [
          {'public_id': 50000049, 'name': 'وكالة همو', 'avatar': null, 'vip': 7, 'phone': '+201000000001'},
          {'public_id': 50000023, 'name': 'النعيمي', 'avatar': null, 'vip': 4, 'phone': '+201000000002'},
        ];
      });
      return;
    }
    try {
      final r = await Supabase.instance.client.rpc('get_agents') as List;
      if (mounted) setState(() { all = [for (final x in r) Map.from(x)]; loading = false; });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = q.text.trim();
    final rows = f.isEmpty ? all : all.where((a) => '${a['public_id']}'.contains(f)).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('وكالة الشحن')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(
            controller: q,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: 'ابحث برقم ID الوكيل', prefixIcon: const Icon(Icons.search, color: gold), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
          ),
          const SizedBox(height: 12),
          if (loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
          for (final a in rows)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withOpacity(.5))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  GestureDetector(
                    onTap: () => openProfile(context, (a['public_id'] as num).toInt()),
                    child: VipAvatar(name: '${a['name']}', url: a['avatar'] as String?, level: ((a['vip'] ?? 0) as num).toInt(), size: 64),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${a['name']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      IdChip((a['public_id'] as num).toInt(), vip: ((a['vip'] ?? 0) as num).toInt()),
                    ]),
                  ),
                ]),
                if ('${a['phone'] ?? ''}'.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      const Text('رقم الواتساب: ', style: TextStyle(color: Colors.white70)),
                      Expanded(child: Text('${a['phone']}', textDirection: TextDirection.ltr, textAlign: TextAlign.right, style: const TextStyle(color: Color(0xFFFFA800), fontWeight: FontWeight.bold))),
                      IconButton(icon: const Icon(Icons.copy, size: 18), onPressed: () { Clipboard.setData(ClipboardData(text: '${a['phone']}')); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتنسخ'))); }),
                      IconButton(
                        icon: const Icon(Icons.chat, size: 20, color: Colors.greenAccent),
                        onPressed: () => launchUrl(Uri.parse('https://wa.me/${'${a['phone']}'.replaceAll(RegExp(r'[^0-9]'), '')}'), mode: LaunchMode.externalApplication),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          if (!loading && rows.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('مفيش وكلاء حالياً', style: TextStyle(color: Colors.white54)))),
        ]),
      ),
    );
  }
}
