import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'imagegift.dart';
import 'main.dart' show demo, gold, card;

const _emoji = {
  'custom': '🎬',
  'balloon': '🎈', 'rose': '🌹', 'mint_tea': '🍵', 'bouquet': '💐', 'drum': '🥁',
  'oud': '🎶', 'trophy': '🏆', 'lamp': '🏮', 'star': '🌟', 'mabkhara': '🪔',
  'crown': '👑', 'peacock': '🦚', 'clover': '🍀', 'dice': '🎲', 'ring': '💍',
  'giftbox': '🎁', 'wheel': '🎡', 'treasure': '💰', 'crystal': '🔮',
  'coffee': '☕', 'envelope': '💌', 'music': '🎵', 'frame': '🖼️', 'medal': '🏅',
  'ticket': '🎫', 'hearts2': '💞', 'rings2': '💍', 'cake': '🎂',
  'fireworks': '🎆', 'crowns2': '👑', 'diamond': '💎', 'car': '🏎️',
  'castle': '🏰', 'galaxy': '🌌', 'jet': '✈️',
  'eg': '🇪🇬', 'sa': '🇸🇦', 'ae': '🇦🇪', 'kw': '🇰🇼', 'qa': '🇶🇦', 'ma': '🇲🇦',
  'dz': '🇩🇿', 'tn': '🇹🇳', 'jo': '🇯🇴', 'lb': '🇱🇧', 'iq': '🇮🇶', 'sd': '🇸🇩',
};

String giftEmoji(String icon) => _emoji[icon] ?? '🎁';

// Tabs, in Mohamed's order: هدية / الحفظ / الدولة / مخصص / CP
const _cats = {
  'gift': 'هدية',
  'keep': 'الحفظ',
  'flags': 'الدولة',
  'custom': 'مخصص',
  'cp': 'CP',
};

// Every old server category maps into one of the five tabs, so nothing is
// dropped: general gifts -> هدية, premium -> الحفظ, flags -> الدولة,
// custom -> مخصص, duo (couple gifts) -> CP.
const _catOf = {
  'hot': 'gift',
  'lucky': 'gift',
  'special': 'gift',
  'premium': 'keep',
  'flags': 'flags',
  'custom': 'custom',
  'duo': 'cp',
};

String catKey(String c) => _catOf[c] ?? (c == 'cp' || c == 'keep' || c == 'gift' ? c : 'gift');

class Gift {
  final String id, name, category, icon;
  String? image;
  final int price;
  final bool lucky, duo;
  Gift(this.id, this.name, this.category, this.price, this.icon, this.lucky, this.duo);
  String get emoji => _emoji[icon] ?? '🎁';
}

String fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class GiftTarget {
  final String publicId, name;
  final bool onMic, isMe;
  GiftTarget(this.publicId, this.name, {this.onMic = false, this.isMe = false});
}

class GiftSheet extends StatefulWidget {
  final String roomId;
  final List<GiftTarget> targets;
  final int coins;
  const GiftSheet({super.key, required this.roomId, required this.targets, required this.coins});
  @override
  State<GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<GiftSheet> {
  List<Gift> gifts = [];
  String cat = Uri.base.queryParameters['cat'] ?? 'gift';
  Gift? sel;
  int qty = 1;
  late int coins = widget.coins;
  final Set<String> targets = {};
  String msg = '';
  bool busy = false;
  bool btnOn = true;
  int sends = 0;
  Timer? idle;

  @override
  void initState() {
    super.initState();
    if (_pool.isNotEmpty) {
      targets.add(_pool.first.publicId);
    } else if (_all.isNotEmpty) {
      targets.add(_all.first.publicId);
    }
    _load();
    if (demo) {
      final q = Uri.base.queryParameters;
      if (q['pick'] == '1') WidgetsBinding.instance.addPostFrameCallback((_) => Future.delayed(const Duration(milliseconds: 600), _pick));
      if (q['confirm'] == '1') {
        WidgetsBinding.instance.addPostFrameCallback((_) => Future.delayed(const Duration(milliseconds: 600), () {
              setState(() => targets.addAll(_pool.map((t) => t.publicId)));
              _send();
            }));
      }
    }
  }

  @override
  void dispose() {
    idle?.cancel();
    super.dispose();
  }

  List<GiftTarget> get _all => widget.targets.toList();

  List<GiftTarget> get _pool => widget.targets.where((t) => !t.isMe).toList();

  bool _sameSet(Iterable<GiftTarget> l) {
    final ids = {for (final t in l) t.publicId};
    return ids.isNotEmpty && ids.length == targets.length && ids.every(targets.contains);
  }

  Future<void> _pick() async {
    final pool = _pool;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (_) => StatefulBuilder(builder: (ctx, setM) {
        void both(VoidCallback f) {
          setM(f);
          setState(() {});
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * .7,
              child: Column(children: [
                const SizedBox(height: 14),
                Row(children: [
                  const SizedBox(width: 16),
                  Text('اختار مين يستلم (${targets.length} من ${pool.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton(onPressed: () => both(() => targets..clear()..addAll(pool.map((t) => t.publicId))), child: const Text('الكل')),
                  TextButton(onPressed: () => both(() => targets.clear()), child: const Text('مسح')),
                ]),
                Expanded(
                  child: pool.isEmpty
                      ? const Center(child: Text('مفيش حد تاني في الغرفة', style: TextStyle(color: Colors.white54)))
                      : ListView(children: [
                          for (final t in pool)
                            CheckboxListTile(
                              value: targets.contains(t.publicId),
                              activeColor: gold,
                              checkColor: Colors.black,
                              title: Text(t.name),
                              subtitle: Text(t.onMic ? 'على المايك' : 'في الغرفة', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              secondary: Icon(t.onMic ? Icons.mic : Icons.person_outline, color: t.onMic ? gold : Colors.white38),
                              onChanged: (v) => both(() => v == true ? targets.add(t.publicId) : targets.remove(t.publicId)),
                            ),
                        ]),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(targets.isEmpty ? 'تم' : 'تم (${targets.length})'),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        );
      }),
    );
    if (mounted) _poke();
  }

  Future<bool> _confirm(Gift g, int n, int total) async {
    final left = coins - total;
    final ok = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF24170B),
          title: const Text('تأكيد الإرسال'),
          content: Text('هتبعت ${g.name} ×$qty لـ $n أشخاص.\nالسعر على كل واحد: ${fmt(g.price * qty)}\nالإجمالي اللي هيتخصم: ${fmt(total)}\nرصيدك بعدها: ${left < 0 ? 'مش كفاية' : fmt(left)}', style: const TextStyle(height: 1.6)),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
              onPressed: left < 0 ? null : () => Navigator.of(ctx).pop(true),
              child: Text('أرسل (${fmt(total)})'),
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  void _poke() {
    idle?.cancel();
    if (!btnOn) setState(() => btnOn = true);
    idle = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => btnOn = false);
    });
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        gifts = [
          Gift('a', 'وردة بلدي', 'hot', 10, 'rose', false, false),
          Gift('b', 'شاي بالنعناع', 'hot', 20, 'mint_tea', false, false),
          Gift('c', 'بالون الفرح', 'hot', 50, 'balloon', false, false),
          Gift('d', 'بوكيه ورد', 'hot', 100, 'bouquet', false, false),
          Gift('e', 'طبلة الفرح', 'hot', 200, 'drum', false, false),
          Gift('f', 'عود أصيل', 'hot', 500, 'oud', false, false),
          Gift('g', 'كأس الأبطال', 'hot', 1000, 'trophy', false, false),
          Gift('h', 'فانوس رمضان', 'hot', 1500, 'lamp', false, false),
          Gift('i', 'نجمة سيناء', 'hot', 5000, 'star', false, false),
          Gift('j', 'بخور ومسك', 'hot', 10000, 'mabkhara', false, false),
          Gift('k', 'تاج النخبة', 'hot', 20000, 'crown', false, false),
          Gift('l', 'طاووس دهبي', 'hot', 45000, 'peacock', false, false),
          (Gift('cola', 'كولا V7', 'special', 50, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_cola.png'),
          (Gift('koshary', 'كشري', 'special', 2000, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_koshary.png'),
          (Gift('dess_cup', 'معشوقة الجماهير', 'special', 50, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_dess_cup.png'),
          (Gift('mosque2', 'الجامع الذهبي', 'special', 100, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_mosque2.png'),
          (Gift('dess_mango', 'نفر حلو مانجو', 'special', 50, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_dess_mango.png'),
          (Gift('pink', 'بينك ليمونيد', 'special', 50, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_pink.png'),
          (Gift('malt_pine', 'مالت V7 أناناس', 'special', 50, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_malt_pineapple.png'),
          (Gift('malt_apple', 'مالت V7 تفاح', 'special', 50, 'img', false, false)..image = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_malt_apple.png'),
        ];
        sel = gifts[3];
      });
      return;
    }
    List r;
    try {
      r = await Supabase.instance.client
          .from('gifts')
          .select('id,name_ar,category,price_coins,icon,lucky,duo,image_url')
          .eq('active', true)
          .order('sort_order');
    } catch (_) {
      if (mounted) setState(() => msg = 'مقدرناش نحمل الهدايا');
      return;
    }
    if (!mounted) return;
    setState(() {
      gifts = [
        for (final x in r)
          (Gift(x['id'], x['name_ar'], x['category'], (x['price_coins'] as num).toInt(),
              x['icon'] ?? '', x['lucky'] == true, x['duo'] == true)..image = x['image_url'])
      ];
    });
  }

  Future<void> _send() async {
    final g = sel;
    if (g == null || targets.isEmpty || busy) return;
    final list = _all.where((t) => targets.contains(t.publicId)).toList();
    if (list.isEmpty) return;
    final total = g.price * qty * list.length;
    if (total > coins) {
      setState(() => msg = 'رصيدك مش كفاية (الإجمالي ${fmt(total)})');
      return;
    }
    if (list.length > 1 && !await _confirm(g, list.length, total)) return;
    if (!mounted) return;
    if (demo) {
      setState(() {
        sends += 1;
        msg = 'اتبعت! 🎉';
      });
      _poke();
      return;
    }
    setState(() {
      busy = true;
      msg = '';
    });
    var win = 0;
    var sent = 0;
    String err = '';
    for (final t in list) {
      try {
        final r = await Supabase.instance.client.rpc('send_gift', params: {
          'p_receiver': int.parse(t.publicId),
          'p_gift': g.id,
          'p_qty': qty,
          'p_room': widget.roomId,
        });
        final m = r as Map;
        win += (m['lucky_payout'] as num).toInt();
        coins = (m['balance'] as num).toInt();
        sent++;
      } catch (e) {
        final str = e.toString();
        err = str.contains('insufficient')
            ? 'رصيدك مش كفاية'
            : str.contains('yourself')
                ? 'مينفعش تبعت لنفسك'
                : 'حصل خطأ. جرب تاني.';
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      if (sent > 0) {
        sends += 1;
        msg = win > 0 ? 'كسبت ${fmt(win)} عملة! 🍀' : 'اتبعت لـ $sent 🎉';
      }
      if (err.isNotEmpty) msg = sent > 0 ? 'اتبعت لـ $sent وبعدين وقف: $err' : err;
    });
    if (sent > 0) _poke();
  }

  @override
  Widget build(BuildContext context) {
    final soon = cat == 'custom';
    final list = soon ? <Gift>[] : gifts.where((g) => catKey(g.category) == cat).toList();
    final h = MediaQuery.of(context).size.height * 0.75;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: SizedBox(
          height: h,
          child: Column(children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(.6))),
                  child: Row(children: [
                    const Icon(Icons.monetization_on, color: gold, size: 18),
                    const SizedBox(width: 4),
                    Text(fmt(coins), style: const TextStyle(fontWeight: FontWeight.bold, color: gold)),
                  ]),
                ),
                const Spacer(),
                Text(targets.isEmpty ? 'الهدايا' : (sel == null ? 'إرسال إلى ${targets.length}' : 'إلى ${targets.length} · الإجمالي ${fmt(sel!.price * qty * targets.length)}'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
              ]),
            ),
            SizedBox(
              height: 46,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), children: [
                for (final e in _cats.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: cat == e.key,
                      showCheckmark: false,
                      selectedColor: gold,
                      backgroundColor: card,
                      labelStyle: TextStyle(color: cat == e.key ? Colors.black : Colors.white70, fontSize: 13),
                      onSelected: (_) => setState(() => cat = e.key),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: soon
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.card_giftcard, size: 84, color: gold.withOpacity(.85)),
                        const SizedBox(height: 12),
                        const Text('قريبًا',
                            style: TextStyle(color: Color(0xFFFFE9A8), fontSize: 26, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        const Text('الهدايا المخصصة جاية قريب',
                            style: TextStyle(color: Colors.white70, fontSize: 14)),
                      ]),
                    )
                  : list.isEmpty
                  ? Center(child: Text(msg.isEmpty ? '...' : msg, style: const TextStyle(color: Colors.white54)))
                  : GridView.count(
                      crossAxisCount: 4,
                      padding: const EdgeInsets.all(12),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.82,
                      children: [
                        for (final g in list)
                          InkWell(
                            onTap: () => setState(() => sel = g),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              decoration: BoxDecoration(
                                color: card,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: sel?.id == g.id ? gold : gold.withOpacity(.2), width: sel?.id == g.id ? 2 : 1),
                              ),
                              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                g.image != null ? giftPicture(g.image!, 34) : Text(g.emoji, style: const TextStyle(fontSize: 30)),
                                const SizedBox(height: 4),
                                Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                                Text(fmt(g.price), style: const TextStyle(fontSize: 11, color: gold)),
                              ]),
                            ),
                          ),
                      ],
                    ),
            ),
            if (msg.isNotEmpty && list.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(msg, style: const TextStyle(fontSize: 15, color: gold))),
            if (!soon)
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                const Center(child: Text('ابعت ل:  ', style: TextStyle(color: Colors.white70))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    avatar: const Icon(Icons.group_add, size: 18, color: Colors.black),
                    label: Text(targets.isEmpty ? 'اختار الأشخاص' : 'اختار الأشخاص (${targets.length})'),
                    backgroundColor: gold,
                    labelStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                    onPressed: _pick,
                  ),
                ),
                if (_pool.any((t) => t.onMic))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: const Text('كل اللي على المايك'),
                      selected: _sameSet(_pool.where((t) => t.onMic)),
                      showCheckmark: false,
                      selectedColor: gold,
                      labelStyle: TextStyle(color: _sameSet(_pool.where((t) => t.onMic)) ? Colors.black : Colors.white70),
                      onSelected: (_) {
                        setState(() => targets
                          ..clear()
                          ..addAll(_pool.where((t) => t.onMic).map((t) => t.publicId)));
                        _poke();
                      },
                    ),
                  ),
                if (_pool.length > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: const Text('كل الغرفة'),
                      selected: _sameSet(_pool),
                      showCheckmark: false,
                      selectedColor: gold,
                      labelStyle: TextStyle(color: _sameSet(_pool) ? Colors.black : Colors.white70),
                      onSelected: (_) {
                        setState(() => targets
                          ..clear()
                          ..addAll(_pool.map((t) => t.publicId)));
                        _poke();
                      },
                    ),
                  ),
                for (final t in _all)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(t.name),
                      selected: targets.contains(t.publicId),
                      showCheckmark: false,
                      selectedColor: gold,
                      labelStyle: TextStyle(color: targets.contains(t.publicId) ? Colors.black : Colors.white70),
                      onSelected: (_) {
                        setState(() {
                          if (targets.contains(t.publicId)) {
                            targets.remove(t.publicId);
                          } else {
                            targets.add(t.publicId);
                          }
                        });
                        _poke();
                      },
                    ),
                  ),
                if (_all.isEmpty)
                  const Center(child: Text('مفيش حد في الغرفة', style: TextStyle(color: Colors.white54))),
              ]),
            ),
            if (!soon)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Row(children: [
                for (final q in [1, 10, 99])
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text('x$q'),
                      selected: qty == q,
                      showCheckmark: false,
                      selectedColor: gold,
                      labelStyle: TextStyle(color: qty == q ? Colors.black : Colors.white70),
                      onSelected: (_) => setState(() => qty = q),
                    ),
                  ),
                const Spacer(),
                AnimatedOpacity(
                  opacity: btnOn ? 1 : 0,
                  duration: const Duration(milliseconds: 450),
                  child: IgnorePointer(
                    ignoring: !btnOn,
                    child: Stack(clipBehavior: Clip.none, children: [
                      GestureDetector(
                        onTap: (sel == null || targets.isEmpty || busy) ? null : _send,
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: const LinearGradient(colors: [Color(0xFFF7F1E1), Color(0xFFC9B686)]),
                            border: Border.all(color: const Color(0xFFFFF7DE), width: 1.4),
                            boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 14)],
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.card_giftcard, color: Color(0xFF2A1B08), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              sel == null ? 'أرسل' : 'أرسل (${fmt(sel!.price * qty * (targets.isEmpty ? 1 : targets.length))})',
                              style: const TextStyle(color: Color(0xFF2A1B08), fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ]),
                        ),
                      ),
                      if (sends > 0)
                        Positioned(
                          top: -8,
                          right: -8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFE8B84A), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black54)),
                            child: Text('×$sends', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black)),
                          ),
                        ),
                    ]),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
