import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo, gold, card, bg;
import 'vipframe.dart';
import 'agents.dart';

String _f(num n) => n.toInt().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
SupabaseClient get _c => Supabase.instance.client;
Widget _rtl(Widget w) => Directionality(textDirection: TextDirection.rtl, child: w);

const vipPoints = [8000, 20000, 60000, 150000, 300000, 600000, 1000000, 2000000];
const vipColors = [Color(0xFF1F7A45), Color(0xFF1C7C8F), Color(0xFF6A3FB5), Color(0xFF7A2E8F), Color(0xFFB07A12), Color(0xFF1D5FA8), Color(0xFF8A2B5E), Color(0xFFB03A1D)];

// ---------------------------------------------------------------- recharge / VIP request
class RechargeScreen extends StatefulWidget {
  final bool vip;
  final int level;
  const RechargeScreen({super.key, this.vip = false, this.level = 1});
  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  List<Map> packs = [];
  List<Map> mine = [];
  final note = TextEditingController();
  final ex = TextEditingController();
  int tab = const String.fromEnvironment('DEMO_TAB') == '1' ? 1 : 0;
  int dia = 0;
  int vipEgp = 1000;
  int coins = 0;
  String? pack;
  String method = 'wallet';
  bool busy = false;
  String msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        coins = 125000;
        dia = 24000;
        packs = [
          for (final p in [[2500, 50], [5000, 100], [12500, 250], [25000, 500], [50000, 1000], [125000, 2500]]) {'id': 'p${p[0]}', 'coins': p[0], 'price_egp': p[1]}
        ];
        pack = packs[2]['id'];
      });
      return;
    }
    try {
      final t = await _c.rpc('transfer_info') as Map;
      final pk = await _c.from('coin_packs').select().eq('active', true).order('sort');
      final w = await _c.from('wallets').select().eq('user_id', _c.auth.currentUser!.id).single();
      final m = await _c.from('payment_requests').select().eq('user_id', _c.auth.currentUser!.id).order('created_at', ascending: false).limit(8);
      setState(() {
        vipEgp = (t['vip_egp'] as num).toInt();
        packs = [for (final x in pk) Map.from(x)];
        if (packs.isNotEmpty) pack = packs[packs.length > 2 ? 2 : 0]['id'];
        coins = (w['balance'] as num).toInt();
        dia = ((w['diamonds'] ?? 0) as num).toInt();
        mine = [for (final x in m) Map.from(x)];
      });
    } catch (_) {
      setState(() => msg = 'مقدرناش نحمل البيانات');
    }
  }

  Map? get _pk => packs.where((p) => p['id'] == pack).cast<Map?>().firstWhere((_) => true, orElse: () => null);

  Future<void> _exchange() async {
    final n = int.tryParse(ex.text.trim()) ?? 0;
    if (n < 100 || n % 100 != 0) {
      setState(() => msg = 'الكمية لازم تكون من مضاعفات 100 وأقل حاجة 100');
      return;
    }
    if (n > dia) {
      setState(() => msg = 'رصيد الألماس مش كفاية');
      return;
    }
    if (demo) {
      setState(() { dia -= n; coins += n ~/ 2; msg = 'تم التبديل ✅'; ex.clear(); });
      return;
    }
    setState(() => busy = true);
    try {
      await _c.rpc('exchange_diamonds', params: {'p_amount': n});
      msg = 'تم التبديل ✅';
      ex.clear();
      await _load();
    } catch (_) {
      msg = 'حصل خطأ في التبديل';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _submit() async {
    if (busy) return;
    if (demo) {
      setState(() => msg = 'اتبعت للمراجعة ✅');
      return;
    }
    setState(() {
      busy = true;
      msg = '';
    });
    try {
      await _c.rpc('request_recharge', params: {'p_kind': widget.vip ? 'vip' : (tab == 1 ? 'diamonds' : 'coins'), 'p_pack': widget.vip ? '${widget.level}' : pack, 'p_note': note.text.trim()});
      msg = 'طلبك اتبعت ✅ هنتواصل معاك من خدمة العملاء قريب.';
      note.clear();
      await _load();
    } catch (e) {
      msg = e.toString().contains('too many') ? 'عندك طلبات كتير تحت المراجعة' : 'حصل خطأ في الإرسال. جرب تاني.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final pk = _pk;
    final amount = widget.vip ? (vipEgp * (20 + 5 * (widget.level - 1)) / 20).round() : (pk?['price_egp'] ?? 0);
    return _rtl(Scaffold(
      appBar: AppBar(title: Text(widget.vip ? 'اشتراك VIP${widget.level} (٣٠ يوم)' : 'شحن الرصيد')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (!widget.vip)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(.6))),
            child: Row(children: [
              for (final t in const [[0, 'عملات'], [1, 'ألماس']])
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() { tab = t[0] as int; msg = ''; }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: tab == t[0] ? const LinearGradient(colors: [Color(0xFFFFA800), Color(0xFFFFE066)]) : null),
                      alignment: Alignment.center,
                      child: Text('${t[1]}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: tab == t[0] ? Colors.black : Colors.white60)),
                    ),
                  ),
                ),
            ]),
          ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(colors: tab == 1 && !widget.vip ? const [Color(0xFF5B2BB5), Color(0xFFB07BFF)] : const [Color(0xFF8A5A08), Color(0xFFFFD36B)])),
          child: Row(children: [
            Icon(tab == 1 && !widget.vip ? Icons.diamond : Icons.monetization_on, color: tab == 1 && !widget.vip ? Colors.white : Colors.black87, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tab == 1 && !widget.vip ? 'رصيد الألماس' : 'رصيدك', style: TextStyle(color: tab == 1 && !widget.vip ? Colors.white70 : Colors.black54)),
              Text(_f(tab == 1 && !widget.vip ? dia : coins), style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: tab == 1 && !widget.vip ? Colors.white : Colors.black)),
            ])),
          ]),
        ),
        if (!widget.vip)
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AgentsScreen())),
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: const LinearGradient(colors: [Color(0xFF0B3A24), Color(0xFF1F7A45)]), border: Border.all(color: gold.withOpacity(.7))),
              child: Row(children: const [
                Icon(Icons.support_agent, color: gold, size: 34),
                SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('وكالة الشحن', style: TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.w900)),
                  Text('اختار وكيل شحن للحصول على أسعار أفضل', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ])),
                Icon(Icons.chevron_left, color: gold),
              ]),
            ),
          ),
        const SizedBox(height: 16),
        if (!widget.vip) ...[
          if (tab == 0) const Text('اختار الباقة', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.85,
            children: [
              for (final p in packs)
                InkWell(
                  onTap: () {
                    if (tab == 1) {
                      ex.text = '${(p['coins'] as num).toInt() * 2}';
                      _exchange();
                    } else {
                      setState(() => pack = p['id']);
                    }
                  },
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF1D0), Color(0xFFFFD98A)]), border: Border.all(color: tab == 0 && pack == p['id'] ? Colors.white : const Color(0xFFFFA800), width: tab == 0 && pack == p['id'] ? 3 : 1)),
                    child: Column(children: [
                      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_f(p['coins']), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF3A2400))),
                        const SizedBox(height: 4),
                        const Icon(Icons.monetization_on, color: Color(0xFFE59A00), size: 30),
                      ])),
                      Container(
                        height: 30,
                        alignment: Alignment.center,
                        color: tab == 1 ? const Color(0xFF5B2BB5) : const Color(0xFFFFB800),
                        child: tab == 1
                            ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text(_f((p['coins'] as num) * 2), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)), const SizedBox(width: 3), const Icon(Icons.diamond, size: 14, color: Color(0xFFD7B6FF))])
                            : Text('EGP ${p['price_egp']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF3A2400))),
                      ),
                    ]),
                  ),
                ),
            ],
          ),
          if (tab == 1) ...[
          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFB07BFF))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('تخصيص عدد العملات', style: TextStyle(color: Color(0xFFD7B6FF), fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              TextField(controller: ex, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: 'كمية الألماس', helperText: 'أقل حاجة 100، ومن مضاعفات 100', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 8),
              Text('هتاخد ${_f((int.tryParse(ex.text.trim()) ?? 0) ~/ 2)} عملة (كل 2 ألماس = 1 عملة)', style: const TextStyle(color: gold)),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : _exchange, style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB07BFF), foregroundColor: Colors.black), child: const Text('بدّل', style: TextStyle(fontWeight: FontWeight.bold)))),
              const SizedBox(height: 6),
              const Text('مثال: 1000 ألماسة = 500 عملة. بتكسب ألماس لما حد يبعتلك هدية.', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ]),
          ),
          ],
        ] else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14)),
            child: Text('اشتراك VIP${widget.level} شهر كامل: \$${20 + 5 * (widget.level - 1)} (حوالي ${_f(amount)} جنيه)', style: const TextStyle(fontSize: 16)),
          ),
        if (tab == 0 || widget.vip) ...[
        const SizedBox(height: 16),
        TextField(
          controller: note,
          maxLength: 300,
          maxLines: 2,
          decoration: InputDecoration(labelText: 'رسالة (اختياري)', hintText: 'مثلا: عايز أدفع فودافون كاش', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
        ),
        const Text('بعد ما تبعت الطلب، فريق خدمة العملاء هيكلمك ويكمل معاك الدفع.', style: TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 8),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
        SizedBox(
          height: 54,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
            onPressed: busy ? null : _submit,
            child: Text(busy ? '...' : tab == 1 && !widget.vip ? 'اطلب شحن ألماس ($amount جنيه)' : 'اطلب الشحن ($amount جنيه)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
        ],
        if (mine.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Text('طلباتي', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
          for (final r in mine)
            ListTile(
              dense: true,
              leading: Icon(r['status'] == 'approved' ? Icons.check_circle : r['status'] == 'rejected' ? Icons.cancel : Icons.hourglass_top, color: r['status'] == 'approved' ? Colors.greenAccent : r['status'] == 'rejected' ? Colors.redAccent : gold),
              title: Text(r['kind'] == 'vip' ? 'اشتراك VIP' : r['kind'] == 'diamonds' ? '${_f(r['coins'])} ألماس' : '${_f(r['coins'])} كوينز'),
              subtitle: Text('${r['amount_egp']} جنيه • ${r['status'] == 'approved' ? 'تمت الموافقة' : r['status'] == 'rejected' ? 'مرفوض' : 'تحت المراجعة'}'),
            ),
        ],
      ]),
    ));
  }
}

// ---------------------------------------------------------------- VIP page
class VipScreen extends StatefulWidget {
  const VipScreen({super.key});
  @override
  State<VipScreen> createState() => _VipScreenState();
}

class _VipScreenState extends State<VipScreen> {
  final _pc = PageController(viewportFraction: .86);
  int page = 0, points = 0, level = 0, coins = 0;
  DateTime? until;
  String msg = '';
  bool busy = false;

  static const perks = [
    ['شارة VIP', Icons.verified, 1], ['إطار الصورة', Icons.account_circle, 1], ['أولوية في الغرفة', Icons.format_list_numbered, 1],
    ['هدايا VIP', Icons.card_giftcard, 2], ['دخول مميز', Icons.directions_car, 2], ['صورة GIF', Icons.gif_box, 3],
    ['زيارة بدون أثر', Icons.directions_walk, 3], ['قائمة الزوار', Icons.visibility, 4], ['إخفاء الهوية', Icons.masks, 4],
    ['إيقاف الرسائل العايمة', Icons.block, 5], ['تسريع المستوى', Icons.speed, 5], ['حماية الغرفة', Icons.shield, 6],
    ['إخفاء من التصنيف', Icons.leaderboard, 6], ['غرفة بلا قيود', Icons.all_inclusive, 7], ['عرض رسالة الترقية', Icons.celebration, 8],
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        points = 104;
        level = 0;
        coins = 125000;
      });
      return;
    }
    try {
      final p = await _c.from('profiles').select('vip_points,vip_level,vip_until').eq('id', _c.auth.currentUser!.id).single();
      final w = await _c.from('wallets').select().eq('user_id', _c.auth.currentUser!.id).single();
      setState(() {
        points = (p['vip_points'] as num).toInt();
        level = (p['vip_level'] as num).toInt();
        until = p['vip_until'] == null ? null : DateTime.tryParse(p['vip_until']);
        coins = (w['balance'] as num).toInt();
      });
    } catch (_) {}
  }

  Future<void> _buy() async {
    if (busy || demo) return;
    setState(() => busy = true);
    try {
      await _c.rpc('buy_vip_with_coins');
      msg = 'تم الاشتراك لمدة ٣٠ يوم ✅';
      await _load();
    } catch (e) {
      msg = e.toString().contains('insufficient') ? 'رصيدك مش كفاية (محتاج 50,000)' : 'حصل خطأ. جرب تاني.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final lv = page + 1;
    final col = vipColors[page];
    return _rtl(Scaffold(
      appBar: AppBar(title: const Text('VIP')),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [col.withOpacity(.55), bg])),
        child: ListView(children: [
          SizedBox(
            height: 210,
            child: PageView.builder(
              controller: _pc,
              itemCount: 8,
              onPageChanged: (i) => setState(() => page = i),
              itemBuilder: (_, i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(colors: [vipColors[i], vipColors[i].withOpacity(.4)]), border: Border.all(color: Colors.white24)),
                child: Row(children: [
                  VipAvatar(name: 'V', level: i + 1, size: 130),
                  const SizedBox(width: 8),
                  Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('VIP${i + 1}', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Color(0xFFFFE08A))),
                    const SizedBox(height: 4),
                    Text('\$${20 + 5 * i} / شهر', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                    Text('${_f(vipPoints[i])} نقطة ترقية', style: const TextStyle(color: Color(0xFFFFE08A), fontWeight: FontWeight.bold)),
                    if (level == i + 1) const Text('مستواك الحالي', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ])),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(minHeight: 8, value: (points / vipPoints[page]).clamp(0, 1).toDouble(), color: gold, backgroundColor: Colors.white12)),
              const SizedBox(height: 6),
              Text('نقاطك: ${_f(points)} / ${_f(vipPoints[page])}${until != null && until!.isAfter(DateTime.now()) ? '   •   اشتراكك لحد ${until!.toLocal().toString().substring(0, 10)}' : ''}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 14),
          Center(child: Text('الامتيازات  ${perks.where((p) => (p[2] as int) <= lv).length}/15', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFFFE08A)))),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), mainAxisSpacing: 10, crossAxisSpacing: 8, childAspectRatio: .95,
            children: [
              for (final p in perks)
                Opacity(
                  opacity: (p[2] as int) <= lv ? 1 : .35,
                  child: Column(children: [
                    Container(width: 58, height: 58, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black38, border: Border.all(color: gold.withOpacity(.6))), child: Icon(p[1] as IconData, color: gold, size: 28)),
                    const SizedBox(height: 4),
                    Text(p[0] as String, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              if (page == 0) SizedBox(width: double.infinity, height: 50, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: busy ? null : _buy, child: const Text('اشترك ٣٠ يوم بـ 50,000 كوين', style: TextStyle(fontWeight: FontWeight.bold)))),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, height: 50, child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: gold), foregroundColor: gold), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RechargeScreen(vip: true, level: page + 1))), child: Text('اشترك VIP${page + 1} بـ \$${20 + 5 * page} (طلب)'))),
              const SizedBox(height: 24),
            ]),
          ),
        ]),
      ),
    ));
  }
}

// ---------------------------------------------------------------- daily reward
const dailyRewards = [100, 100, 150, 150, 200, 250, 1000];

Future<void> showDaily(BuildContext context) async {
  int streak = 0;
  bool claimed = false;
  if (demo) {
    streak = 2;
  } else {
    try {
      final s = await _c.rpc('daily_status') as Map;
      streak = (s['streak'] as num).toInt();
      claimed = s['claimed_today'] == true;
    } catch (_) {
      return;
    }
  }
  if (!context.mounted) return;
  await showDialog(context: context, builder: (_) => _DailyDialog(streak: streak, claimed: claimed));
}

class _DailyDialog extends StatefulWidget {
  final int streak;
  final bool claimed;
  const _DailyDialog({required this.streak, required this.claimed});
  @override
  State<_DailyDialog> createState() => _DailyDialogState();
}

class _DailyDialogState extends State<_DailyDialog> {
  late int streak = widget.streak;
  late bool claimed = widget.claimed;
  String msg = '';

  Future<void> _claim() async {
    if (demo) {
      setState(() {
        streak++;
        claimed = true;
        msg = 'استلمت ${dailyRewards[streak - 1]} كوين 🎉';
      });
      return;
    }
    try {
      final r = await _c.rpc('claim_daily') as Map;
      setState(() {
        streak = (r['streak'] as num).toInt();
        claimed = true;
        msg = 'استلمت ${_f(r['reward'])} كوين 🎉';
      });
    } catch (_) {
      setState(() => msg = 'استلمت النهارده خلاص');
    }
  }

  Widget _cell(int i) {
    final done = i < streak;
    final today = !claimed && i == streak % 7 && streak < 7 || (!claimed && streak >= 7 && i == 0);
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: done ? const Color(0xFF3A2A08) : Colors.black54, border: Border.all(color: today ? gold : done ? gold.withOpacity(.6) : Colors.white24, width: today ? 2 : 1)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('يوم ${i + 1}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
        Text(i == 6 ? '🎁' : '🪙', style: const TextStyle(fontSize: 26)),
        Text('${_f(dailyRewards[i])}', style: const TextStyle(fontWeight: FontWeight.bold, color: gold, fontSize: 13)),
        if (done) const Icon(Icons.check_circle, size: 14, color: Colors.greenAccent),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _rtl(Dialog(
      backgroundColor: const Color(0xFF120C06),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: gold, width: 2)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('تسجيل الدخول اليومي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: gold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 250,
            child: Row(children: [
              Expanded(child: Column(children: [
                Expanded(child: Row(children: [for (final i in [0, 1, 2]) Expanded(child: Padding(padding: const EdgeInsets.all(3), child: _cell(i)))])),
                Expanded(child: Row(children: [for (final i in [3, 4, 5]) Expanded(child: Padding(padding: const EdgeInsets.all(3), child: _cell(i)))])),
              ])),
              SizedBox(width: 84, child: Padding(padding: const EdgeInsets.all(3), child: _cell(6))),
            ]),
          ),
          const SizedBox(height: 8),
          Text('سجلت دخول لمدة $streak يوم', style: const TextStyle(color: Colors.white70)),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(msg, style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, height: 46, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: claimed ? () => Navigator.pop(context) : _claim, child: Text(claimed ? 'تمام' : 'تسجيل الدخول', style: const TextStyle(fontWeight: FontWeight.bold)))),
        ]),
      ),
    ));
  }
}

// ---------------------------------------------------------------- profile edit + invite
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});
  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final name = TextEditingController();
  final code = TextEditingController();
  String? gender;
  DateTime? birth;
  String myCode = '', msg = '';
  bool invited = false;
  String? avatar;
  bool noTrace = false;
  int vipLv = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      name.text = 'محمد';
      myCode = 'A1B2C3';
      return;
    }
    try {
      final p = await _c.from('profiles').select('display_name,gender,birth_date,invite_code,invited_by,avatar_url,no_trace,vip_level,role').eq('id', _c.auth.currentUser!.id).single();
      setState(() {
        name.text = p['display_name'] ?? '';
        gender = p['gender'];
        birth = p['birth_date'] == null ? null : DateTime.tryParse(p['birth_date']);
        myCode = p['invite_code'] ?? '';
        invited = p['invited_by'] != null;
        avatar = p['avatar_url'];
        noTrace = p['no_trace'] == true;
        vipLv = (p['vip_level'] as num).toInt();
        if (p['role'] == 'owner' || p['role'] == 'admin') vipLv = vipLv < 3 ? 3 : vipLv;
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    if (demo) return setState(() => msg = 'اتحفظ ✅');
    try {
      await _c.rpc('update_my_profile', params: {'p_name': name.text, 'p_gender': gender, 'p_birth': birth?.toIso8601String().substring(0, 10)});
      setState(() => msg = 'اتحفظ ✅');
    } catch (_) {
      setState(() => msg = 'حصل خطأ. جرب تاني.');
    }
  }

  Future<void> _pickAvatar() async {
    if (demo) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return;
    try {
      final bytes = await x.readAsBytes();
      final isGif = x.name.toLowerCase().endsWith('.gif') || (bytes.length > 3 && bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46);
      if (bytes.length > 6 * 1024 * 1024) {
        setState(() => msg = 'الصورة كبيرة (أكتر من 6 ميجا)');
        return;
      }
      final ext = isGif ? 'gif' : 'jpg';
      final path = '${_c.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _c.storage.from('avatars').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: isGif ? 'image/gif' : 'image/jpeg'));
      final url = _c.storage.from('avatars').getPublicUrl(path);
      await _c.from('profiles').update({'avatar_url': url}).eq('id', _c.auth.currentUser!.id);
      setState(() {
        avatar = url;
        msg = 'اتغيرت الصورة ✅';
      });
    } catch (_) {
      setState(() => msg = 'مقدرناش نرفع الصورة');
    }
  }

  Future<void> _useCode() async {
    try {
      final r = await _c.rpc('use_invite', params: {'p_code': code.text}) as Map;
      setState(() {
        msg = 'تمام! أنت وصاحبك خدتوا ${_f(r['bonus'])} كوين 🎉';
        invited = true;
      });
    } catch (e) {
      setState(() => msg = e.toString().contains('already') ? 'استخدمت كود قبل كده' : 'الكود غلط');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _rtl(Scaffold(
      appBar: AppBar(title: const Text('تعديل الملف الشخصي')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: GestureDetector(
            onTap: _pickAvatar,
            child: Stack(children: [
              CircleAvatar(radius: 48, backgroundColor: gold, backgroundImage: avatar != null && avatar!.isNotEmpty ? NetworkImage(avatar!) : null, child: avatar != null && avatar!.isNotEmpty ? null : const Icon(Icons.person, size: 50, color: Colors.black)),
              const Positioned(bottom: 0, left: 0, child: CircleAvatar(radius: 15, backgroundColor: Colors.black87, child: Icon(Icons.camera_alt, size: 16, color: gold))),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        TextField(controller: name, maxLength: 30, decoration: const InputDecoration(labelText: 'الاسم')),
        const SizedBox(height: 8),
        const Text('النوع'),
        Row(children: [
          Expanded(child: RadioListTile<String>(value: 'male', groupValue: gender, onChanged: (v) => setState(() => gender = v), title: const Text('ذكر'))),
          Expanded(child: RadioListTile<String>(value: 'female', groupValue: gender, onChanged: (v) => setState(() => gender = v), title: const Text('أنثى'))),
        ]),
        ListTile(
          tileColor: card,
          leading: const Icon(Icons.cake, color: gold),
          title: Text(birth == null ? 'تاريخ الميلاد' : birth!.toIso8601String().substring(0, 10)),
          onTap: () async {
            final d = await showDatePicker(context: context, initialDate: birth ?? DateTime(2000), firstDate: DateTime(1940), lastDate: DateTime.now().subtract(const Duration(days: 365 * 13)));
            if (d != null) setState(() => birth = d);
          },
        ),
        const SizedBox(height: 12),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, minimumSize: const Size.fromHeight(48)), onPressed: _save, child: const Text('حفظ')),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.all(10), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
        SwitchListTile(
          value: noTrace,
          onChanged: vipLv >= 3
              ? (v) async {
                  try {
                    await _c.rpc('set_no_trace', params: {'p_on': v});
                    setState(() => noTrace = v);
                  } catch (_) {}
                }
              : null,
          title: const Text('زيارة بدون أثر (VIP3 أو صاحب التطبيق)'),
          subtitle: const Text('تدخل الغرفة من غير رسالة ترحيب'),
        ),
        const Divider(height: 36),
        const Text('كود الدعوة بتاعك', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
        Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(12)), child: Center(child: SelectableText(myCode, style: const TextStyle(fontSize: 28, letterSpacing: 4, fontWeight: FontWeight.bold)))),
        const Padding(padding: EdgeInsets.only(top: 6), child: Text('لما حد يدخل الكود ده، انت وهو بتاخدوا 500 كوين.', style: TextStyle(color: Colors.white60, fontSize: 12))),
        if (!invited) ...[
          const SizedBox(height: 16),
          TextField(controller: code, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: 'عندك كود دعوة من صاحبك؟', suffixIcon: TextButton(onPressed: _useCode, child: const Text('تفعيل')))),
        ],
      ]),
    ));
  }
}

// ---------------------------------------------------------------- admin: payment requests
class PaymentsAdminScreen extends StatefulWidget {
  const PaymentsAdminScreen({super.key});
  @override
  State<PaymentsAdminScreen> createState() => _PaymentsAdminScreenState();
}

class _PaymentsAdminScreenState extends State<PaymentsAdminScreen> {
  List<Map> rows = [];
  String msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() => rows = [
            {'id': '1', 'kind': 'coins', 'coins': 12500, 'amount_egp': 250, 'method': 'wallet', 'status': 'pending', 'receipt_path': 'x', 'profiles': {'display_name': 'أحمد', 'public_id': 10015}},
            {'id': '2', 'kind': 'vip', 'coins': 0, 'amount_egp': 1000, 'method': 'bank', 'status': 'approved', 'receipt_path': 'x', 'profiles': {'display_name': 'سارة', 'public_id': 10021}},
          ]);
      return;
    }
    try {
      final r = await _c.from('payment_requests').select('*, profiles(display_name,public_id)').order('created_at', ascending: false).limit(60);
      setState(() => rows = [for (final x in r) Map.from(x)]);
    } catch (_) {
      setState(() => msg = 'مقدرناش نحمل الطلبات');
    }
  }

  Future<void> _review(Map r, bool ok) async {
    try {
      await _c.rpc('admin_review_payment', params: {'p_id': r['id'], 'p_approve': ok});
      msg = ok ? 'تمت الموافقة وزودنا الرصيد ✅' : 'اترفض';
    } catch (_) {
      msg = 'حصل خطأ';
    }
    await _load();
  }

  Future<void> _open(Map r) async {
    String? url;
    if (!demo) {
      try {
        if (r['receipt_path'] != 'none') url = await _c.storage.from('receipts').createSignedUrl(r['receipt_path'], 300);
      } catch (_) {}
    }
    if (!mounted) return;
    final pending = r['status'] == 'pending';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1B1109),
      builder: (ctx) => _rtl(SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${r['profiles']?['display_name']} (ID ${r['profiles']?['public_id']})  •  ${r['kind'] == 'vip' ? 'VIP${r['coins']}' : '${_f(r['coins'])} ${r['kind'] == 'diamonds' ? 'ألماس' : 'كوين'}'}  •  ${r['amount_egp']} جنيه', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (url != null) ConstrainedBox(constraints: const BoxConstraints(maxHeight: 380), child: Image.network(url)) else Text((r['note'] ?? '').toString().isEmpty ? 'طلب شحن بدون إيصال، كلّم المستخدم من خدمة العملاء' : 'رسالته: ${r['note']}'),
            const SizedBox(height: 10),
            if (pending)
              Row(children: [
                Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.green), onPressed: () { Navigator.pop(ctx); _review(r, true); }, child: const Text('موافقة'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () { Navigator.pop(ctx); _review(r, false); }, child: const Text('رفض'))),
              ]),
          ]),
        ),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _rtl(Scaffold(
      appBar: AppBar(title: const Text('طلبات الشحن والاشتراك')),
      body: ListView(children: [
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.all(10), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
        for (final r in rows)
          ListTile(
            leading: Icon(r['status'] == 'approved' ? Icons.check_circle : r['status'] == 'rejected' ? Icons.cancel : Icons.hourglass_top, color: r['status'] == 'approved' ? Colors.greenAccent : r['status'] == 'rejected' ? Colors.redAccent : gold),
            title: Text('${r['profiles']?['display_name']} • ${r['kind'] == 'vip' ? 'VIP${r['coins']}' : '${_f(r['coins'])} ${r['kind'] == 'diamonds' ? 'ألماس' : 'كوين'}'}'),
            subtitle: Text('${r['amount_egp']} جنيه • ${r['method']} • ${r['status']}'),
            onTap: () => _open(r),
          ),
        if (rows.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('مفيش طلبات'))),
      ]),
    ));
  }
}
