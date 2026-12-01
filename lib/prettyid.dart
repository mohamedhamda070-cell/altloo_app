import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'badges.dart';
import 'main.dart' show demo, gold, card;

SupabaseClient get _c => Supabase.instance.client;

/// User screen: browse the pretty numbers the owner offers and ask for one. No price is shown unless the owner set one.
class PrettyIdsScreen extends StatefulWidget {
  const PrettyIdsScreen({super.key});
  @override
  State<PrettyIdsScreen> createState() => _PrettyIdsScreenState();
}

class _PrettyIdsScreenState extends State<PrettyIdsScreen> {
  List<Map> items = [];
  Map? mine;
  bool loading = true;
  String msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        items = [
          {'public_id': 7777, 'price_egp': null},
          {'public_id': 8888, 'price_egp': 150},
          {'public_id': 12345, 'price_egp': null},
          {'public_id': 99999, 'price_egp': null},
        ];
      });
      return;
    }
    try {
      final r = await _c.rpc('list_pretty_ids') as List;
      final m = await _c.rpc('my_pretty_request');
      if (!mounted) return;
      setState(() {
        items = [for (final x in r) Map.from(x)];
        mine = m is Map ? Map.from(m) : null;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _ask(int id) async {
    if (demo) return;
    try {
      await _c.rpc('request_pretty_id', params: {'p_wanted': id});
      msg = 'اتبعت طلبك ✅ الإدارة هتتواصل معاك وتفعّل الرقم.';
    } catch (e) {
      final s = '$e';
      msg = s.contains('pending') ? 'عندك طلب لسه شغال' : s.contains('taken') ? 'الرقم ده اتحجز' : 'حصل خطأ';
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('أرقام مميزة')),
        body: loading
            ? const Center(child: CircularProgressIndicator(color: gold))
            : ListView(padding: const EdgeInsets.all(16), children: [
                const Text('اختار رقم مميز واطلبه. بعد ما الإدارة تفعّله بيتغير الـ ID بتاعك وتظهر الأرقام المميزة بألوان متحركة.', style: TextStyle(color: Colors.white70)),
                if (mine != null)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold)),
                    child: Text('طلبك للرقم ${mine!['wanted']}: ${mine!['status'] == 'pending' ? 'قيد المراجعة ⏳' : mine!['status'] == 'approved' ? 'اتفعّل ✅' : 'اترفض ❌'}', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
                  ),
                if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(msg, style: const TextStyle(color: gold))),
                const SizedBox(height: 14),
                if (items.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('مفيش أرقام متاحة دلوقتي'))),
                for (final x in items)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(.3))),
                    child: Row(children: [
                      IdChip((x['public_id'] as num).toInt()),
                      const Spacer(),
                      if (x['price_egp'] != null) Padding(padding: const EdgeInsets.only(left: 10), child: Text('${x['price_egp']} جنيه', style: const TextStyle(color: gold))),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                        onPressed: mine?['status'] == 'pending' ? null : () => _ask((x['public_id'] as num).toInt()),
                        child: const Text('اطلبه'),
                      ),
                    ]),
                  ),
              ]),
      ),
    );
  }
}

/// Owner screen: add numbers to the offer and approve or reject requests.
class PrettyAdminScreen extends StatefulWidget {
  const PrettyAdminScreen({super.key});
  @override
  State<PrettyAdminScreen> createState() => _PrettyAdminScreenState();
}

class _PrettyAdminScreenState extends State<PrettyAdminScreen> {
  final numCtl = TextEditingController();
  final price = TextEditingController();
  List<Map> reqs = [], offers = [];
  String msg = '';

  @override
  void initState() {
    super.initState();
    if (demo) {
      reqs = [
        {'id': '1', 'wanted': 8888, 'display_name': 'سارة', 'public_id': 10021, 'status': 'pending'}
      ];
      offers = [
        {'public_id': 7777, 'price_egp': null},
        {'public_id': 8888, 'price_egp': 150}
      ];
      return;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _c.rpc('admin_pretty_requests') as List;
      final o = await _c.rpc('list_pretty_ids') as List;
      if (mounted) setState(() {
        reqs = [for (final x in r) Map.from(x)];
        offers = [for (final x in o) Map.from(x)];
      });
    } catch (_) {}
  }

  Future<void> _do(String fn, Map<String, dynamic> p, String ok) async {
    if (demo) return;
    try {
      await _c.rpc(fn, params: p);
      msg = ok;
    } catch (e) {
      msg = 'حصل خطأ: ${('$e').length > 70 ? ('$e').substring(0, 70) : e}';
    }
    await _load();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الأرقام المميزة')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('أضف رقم للعرض (السعر اختياري ومش بيظهر لو سبته فاضي).', style: TextStyle(color: Colors.white70)),
          TextField(controller: numCtl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الرقم (مثال 7777)')),
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر بالجنيه (اختياري)')),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () {
              final n = int.tryParse(numCtl.text.trim());
              if (n == null) return;
              _do('admin_add_pretty', {'p_id': n, 'p_price': int.tryParse(price.text.trim())}, 'اتضاف ✅');
              numCtl.clear();
              price.clear();
            },
            child: const Text('إضافة للعرض'),
          ),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(msg, style: const TextStyle(color: gold))),
          const SizedBox(height: 18),
          const Text('الطلبات', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
          if (reqs.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('مفيش طلبات')),
          for (final r in reqs)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(.3))),
              child: ListTile(
                title: Text('${r['display_name']} (ID ${r['public_id']}) يطلب ${r['wanted']}'),
                subtitle: Text(r['status'] == 'pending' ? 'قيد المراجعة' : '${r['status']}'),
                trailing: r['status'] != 'pending'
                    ? null
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(icon: const Icon(Icons.check_circle, color: Colors.greenAccent), onPressed: () => _do('admin_resolve_pretty', {'p_req': r['id'], 'p_approve': true}, 'اتفعّل ✅')),
                        IconButton(icon: const Icon(Icons.cancel, color: Colors.redAccent), onPressed: () => _do('admin_resolve_pretty', {'p_req': r['id'], 'p_approve': false}, 'اترفض')),
                      ]),
              ),
            ),
          const SizedBox(height: 18),
          const Text('المعروض حالياً', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
          for (final o in offers)
            ListTile(
              leading: IdChip((o['public_id'] as num).toInt()),
              title: Text(o['price_egp'] == null ? 'من غير سعر' : '${o['price_egp']} جنيه'),
              trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _do('admin_remove_pretty', {'p_id': o['public_id']}, 'اتشال')),
            ),
        ]),
      ),
    );
  }
}
