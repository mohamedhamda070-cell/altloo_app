import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'badges.dart';
import 'main.dart' show demo, gold, card;

/// وكالة مضيفين: a user applies to activate a hosts agency, the owner approves,
/// then other users can join it.
class HostAgencyScreen extends StatefulWidget {
  const HostAgencyScreen({super.key});
  @override
  State<HostAgencyScreen> createState() => _HostAgencyScreenState();
}

class _HostAgencyScreenState extends State<HostAgencyScreen> {
  List<Map> rows = [];
  bool loading = true, admin = false;
  String msg = '';
  final name = TextEditingController();
  SupabaseClient get _c => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        admin = true;
        rows = [
          {'id': '1', 'name': 'وكالة النجوم', 'status': 'active', 'owner_public_id': 50000049, 'owner_name': 'همو', 'members': 12, 'joined': false, 'mine': false},
          {'id': '2', 'name': 'وكالة الأمل', 'status': 'pending', 'owner_public_id': 50000023, 'owner_name': 'النعيمي', 'members': 1, 'joined': false, 'mine': false},
        ];
      });
      return;
    }
    try {
      final p = await _c.from('profiles').select('role').eq('id', _c.auth.currentUser!.id).single();
      admin = p['role'] == 'owner' || p['role'] == 'admin';
      final r = await _c.rpc('list_host_agencies', params: {'p_all': admin}) as List;
      rows = [for (final x in r) Map.from(x)];
    } catch (_) {
      msg = 'مقدرناش نحمل البيانات';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _do(String fn, Map<String, dynamic> p, String ok) async {
    if (demo) {
      setState(() => msg = ok);
      return;
    }
    try {
      await _c.rpc(fn, params: p);
      msg = ok;
    } catch (_) {
      msg = 'حصل خطأ';
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    Map? mine;
    for (final r in rows) {
      if (r['mine'] == true) mine = r;
    }
    final active = rows.where((r) => r['status'] == 'active').toList();
    final pending = rows.where((r) => r['status'] == 'pending' && r['mine'] != true).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('وكالة مضيفين')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (mine == null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(.5))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('فعّل وكالة مضيفين', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 17)),
                const SizedBox(height: 4),
                const Text('ابعت طلب باسم وكالتك، وبعد موافقة المالك تظهر للكل وتقدر تضم مضيفين.', style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 10),
                TextField(controller: name, maxLength: 40, decoration: InputDecoration(labelText: 'اسم الوكالة', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                    onPressed: () => _do('apply_host_agency', {'p_name': name.text.trim()}, 'الطلب اتبعت ✅'),
                    child: const Text('فعّل الوكالة', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold)),
              child: Row(children: [
                const Icon(Icons.business, color: gold, size: 34),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('وكالتك: ${mine['name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(mine['status'] == 'active' ? 'مفعّلة • ${mine['members']} مضيف' : mine['status'] == 'pending' ? 'تحت المراجعة' : 'اترفضت', style: const TextStyle(color: gold)),
                ])),
              ]),
            ),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
          if (admin && pending.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('طلبات تفعيل (للمالك)', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
            for (final r in pending)
              ListTile(
                tileColor: card,
                title: Text('${r['name']}'),
                subtitle: Text('${r['owner_name']} (ID ${r['owner_public_id']})'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.check_circle, color: Colors.greenAccent), onPressed: () => _do('admin_review_agency', {'p_id': r['id'], 'p_approve': true}, 'اتفعلت ✅')),
                  IconButton(icon: const Icon(Icons.cancel, color: Colors.redAccent), onPressed: () => _do('admin_review_agency', {'p_id': r['id'], 'p_approve': false}, 'اترفضت')),
                ]),
              ),
          ],
          const SizedBox(height: 14),
          const Text('الوكالات المفعّلة', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
          if (loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
          if (!loading && active.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('مفيش وكالات لسه', style: TextStyle(color: Colors.white54)))),
          for (final r in active)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Row(children: [IdChip((r['owner_public_id'] as num).toInt()), const SizedBox(width: 8), Text('${r['members']} مضيف', style: const TextStyle(color: Colors.white60, fontSize: 12))]),
                ])),
                if (r['mine'] != true)
                  r['joined'] == true
                      ? OutlinedButton(onPressed: () => _do('join_host_agency', {'p_agency': r['id'], 'p_on': false}, 'خرجت من الوكالة'), child: const Text('خروج'))
                      : FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                          onPressed: () => _do('join_host_agency', {'p_agency': r['id'], 'p_on': true}, 'انضميت للوكالة ✅'),
                          child: const Text('انضم'),
                        ),
              ]),
            ),
        ]),
      ),
    );
  }
}
