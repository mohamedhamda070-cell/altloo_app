import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo;

const _emoji = {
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

const _cats = {
  'hot': 'الأكثر طلب',
  'lucky': 'الحظ',
  'special': 'مميزة',
  'duo': 'ثنائية',
  'premium': 'فخمة',
  'flags': 'أعلام',
};

class Gift {
  final String id, name, category, icon;
  final int price;
  final bool lucky, duo;
  Gift(this.id, this.name, this.category, this.price, this.icon, this.lucky, this.duo);
  String get emoji => _emoji[icon] ?? '🎁';
}

String fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class GiftTarget {
  final String publicId, name;
  GiftTarget(this.publicId, this.name);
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
  String cat = 'hot';
  Gift? sel;
  int qty = 1;
  late int coins = widget.coins;
  GiftTarget? target;
  String msg = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.targets.isNotEmpty) target = widget.targets.first;
    _load();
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
        ];
        sel = gifts[3];
      });
      return;
    }
    final r = await Supabase.instance.client
        .from('gifts')
        .select('id,name_ar,category,price_coins,icon,lucky,duo')
        .eq('active', true)
        .order('sort_order');
    setState(() {
      gifts = [
        for (final x in r)
          Gift(x['id'], x['name_ar'], x['category'], (x['price_coins'] as num).toInt(),
              x['icon'] ?? '', x['lucky'] == true, x['duo'] == true)
      ];
    });
  }

  Future<void> _send() async {
    final g = sel, t = target;
    if (g == null || t == null || busy) return;
    if (demo) {
      setState(() => msg = 'اتبعت! 🎉');
      return;
    }
    setState(() {
      busy = true;
      msg = '';
    });
    try {
      final r = await Supabase.instance.client.rpc('send_gift', params: {
        'p_receiver': int.parse(t.publicId),
        'p_gift': g.id,
        'p_qty': qty,
        'p_room': widget.roomId,
      });
      final m = r as Map;
      final win = (m['lucky_payout'] as num).toInt();
      setState(() {
        coins = (m['balance'] as num).toInt();
        msg = win > 0 ? 'كسبت ${fmt(win)} عملة! 🍀' : 'اتبعت! 🎉';
      });
    } catch (e) {
      final s = e.toString();
      setState(() => msg = s.contains('insufficient')
          ? 'رصيدك مش كفاية'
          : s.contains('yourself')
              ? 'مينفعش تبعت لنفسك'
              : 'حصل خطأ. جرب تاني.');
    }
    setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final list = demo ? gifts : gifts.where((g) => g.category == cat).toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(children: [
            const SizedBox(height: 10),
            Row(children: [
              const SizedBox(width: 16),
              const Icon(Icons.monetization_on, color: Colors.amber),
              const SizedBox(width: 6),
              Text(fmt(coins), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              const Text('الهدايا', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 16),
            ]),
            SizedBox(
              height: 48,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                for (final e in _cats.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: cat == e.key,
                      onSelected: (_) => setState(() => cat = e.key),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: 4,
                padding: const EdgeInsets.all(12),
                mainAxisSpacing: 10,
                crossAxisSpacing: 8,
                childAspectRatio: 0.85,
                children: [
                  for (final g in list)
                    InkWell(
                      onTap: () => setState(() => sel = g),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel?.id == g.id ? Colors.white : Colors.white12, width: sel?.id == g.id ? 2 : 1),
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(g.emoji, style: const TextStyle(fontSize: 30)),
                          const SizedBox(height: 4),
                          Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                          Text(fmt(g.price), style: const TextStyle(fontSize: 11, color: Colors.amber)),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
            if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(msg, style: const TextStyle(fontSize: 15))),
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                const Center(child: Text('ابعت ل:  ', style: TextStyle(color: Colors.white70))),
                for (final t in widget.targets)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(t.name),
                      selected: target?.publicId == t.publicId,
                      onSelected: (_) => setState(() => target = t),
                    ),
                  ),
                if (widget.targets.isEmpty)
                  const Center(child: Text('مفيش حد على المايك', style: TextStyle(color: Colors.white54))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Row(children: [
                for (final q in [1, 10, 99])
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(label: Text('x$q'), selected: qty == q, onSelected: (_) => setState(() => qty = q)),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: (sel == null || target == null || busy) ? null : _send,
                  child: Text(sel == null ? 'ابعت' : 'ابعت (${fmt(sel!.price * qty)})'),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
