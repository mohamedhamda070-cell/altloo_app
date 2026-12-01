import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart' show demo, gold, bg, card;

/// Owner-only: the daily free coins every user gets. Resets at Cairo midnight.
/// Paid, recharged and owner-granted coins are never reset.
class DailyCoinsScreen extends StatefulWidget {
  const DailyCoinsScreen({super.key});
  @override
  State<DailyCoinsScreen> createState() => _DailyCoinsScreenState();
}

class _DailyCoinsScreenState extends State<DailyCoinsScreen> {
  final c = TextEditingController();
  bool enabled = true, loading = true;
  int users = 0;
  String msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        c.text = '2500000';
        users = 3;
        loading = false;
      });
      return;
    }
    try {
      final r = Map.from(await Supabase.instance.client.rpc('admin_daily_get') as Map);
      setState(() {
        c.text = '${r['amount']}';
        enabled = r['enabled'] == true;
        users = ((r['users'] ?? 0) as num).toInt();
        loading = false;
      });
    } catch (_) {
      setState(() {
        loading = false;
        msg = 'مقدرناش نحمل الإعدادات';
      });
    }
  }

  Future<void> _save({bool now = false}) async {
    final n = int.tryParse(c.text.replaceAll(',', '').trim());
    if (n == null || n < 0) {
      setState(() => msg = 'اكتب رقم صح');
      return;
    }
    if (demo) {
      setState(() => msg = 'اتحفظ (ديمو)');
      return;
    }
    try {
      final r = await Supabase.instance.client.rpc('admin_daily_set', params: {'p_amount': n, 'p_enabled': enabled, 'p_apply_now': now});
      setState(() => msg = now ? 'اتحفظ واتطبق دلوقتي على $r مستخدم ✅' : 'اتحفظ ✅ بيتطبق كل يوم 12 بالليل (توقيت القاهرة)');
    } catch (_) {
      setState(() => msg = 'الحفظ فشل');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(backgroundColor: bg, title: const Text('الكوينز اليومية للمستخدمين')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withOpacity(.3))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SwitchListTile(contentPadding: EdgeInsets.zero, value: enabled, activeColor: gold, onChanged: (v) => setState(() => enabled = v), title: const Text('التجديد اليومي شغال')),
                    const SizedBox(height: 8),
                    TextField(controller: c, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'كوينز كل مستخدم في اليوم', border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    const Text('الساعة 12 بالليل (توقيت القاهرة) رصيد اليوم بيتصفر وبيتشحن بالمبلغ ده لوحده من السيرفر. الكوينز المشتراة أو اللي انت ضفتها لمستخدم عمرها ما بتتصفر، وبيتصرف من المجاني الأول.', style: TextStyle(color: Colors.white60, fontSize: 12)),
                    const SizedBox(height: 6),
                    Text('عدد المستخدمين (من غير الأونر): $users', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    const SizedBox(height: 14),
                    FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)), onPressed: () => _save(), child: const Text('حفظ')),
                    const SizedBox(height: 8),
                    OutlinedButton(onPressed: () => _save(now: true), child: const Text('احفظ وطبّق دلوقتي على الكل')),
                  ]),
                ),
                if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
              ]),
      ),
    );
  }
}
