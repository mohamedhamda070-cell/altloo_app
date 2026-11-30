import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo, gold, card;
import 'room.dart' show rankName, rankColor;
import 'wallet.dart' show RechargeScreen;

SupabaseClient get _c => Supabase.instance.client;

/// Gradient colors for each chat bubble asset id.
List<Color>? bubbleColors(String id) => const {
      'rose': [Color(0xFF8A2A5C), Color(0xFFD65DA0)],
      'blue': [Color(0xFF14507A), Color(0xFF37A6E0)],
      'green': [Color(0xFF145A3A), Color(0xFF3DBE7A)],
      'purple': [Color(0xFF4A1E7A), Color(0xFF9A5BE0)],
      'flame': [Color(0xFF8A1E0E), Color(0xFFF2832B)],
      'gold': [Color(0xFF7A5314), Color(0xFFE8B84A)],
    }[id];

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  List<Map> items = [];
  final Map<String, bool> owned = {}; // id -> equipped
  int coins = 0;
  String kind = 'entrance';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        coins = 12000;
        items = [
          {'id': 'ent_eagle', 'kind': 'entrance', 'name_ar': 'النسر الذهبي', 'price': 5000, 'asset': 'eagle'},
          {'id': 'ent_dragon', 'kind': 'entrance', 'name_ar': 'التنين الناري', 'price': 5000, 'asset': 'dragon'},
          {'id': 'ent_car', 'kind': 'entrance', 'name_ar': 'السيارة الخارقة', 'price': 5000, 'asset': 'car'},
          {'id': 'ent_bike', 'kind': 'entrance', 'name_ar': 'الدراجة الكهربائية', 'price': 5000, 'asset': 'bike'},
        ];
        owned['ent_eagle'] = true;
      });
      return;
    }
    try {
      final it = await _c.from('store_items').select().eq('active', true).order('sort');
      final ui = await _c.from('user_items').select();
      final w = await _c.from('wallets').select().eq('user_id', _c.auth.currentUser!.id).single();
      if (!mounted) return;
      setState(() {
        items = [for (final x in it) Map.from(x)];
        owned
          ..clear()
          ..addAll({for (final u in ui) '${u['item_id']}': u['equipped'] == true});
        coins = (w['balance'] as num).toInt();
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  void _msg(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _tap(Map it) async {
    final id = '${it['id']}';
    final has = owned.containsKey(id);
    if (it['kind'] == 'entrance' && !has) {
      await showDialog(context: context, builder: (_) => FxPreview(asset: '${it['asset']}'));
    }
    if (!mounted) return;
    if (has) {
      final on = !(owned[id] ?? false);
      try {
        if (!demo) await _c.rpc('equip_item', params: {'p_item': id, 'p_on': on});
        await _load();
        if (demo) setState(() => owned[id] = on);
        _msg(on ? 'اتفعّل ✅' : 'اتقفل');
      } catch (_) {
        _msg('حصل خطأ');
      }
      return;
    }
    final price = (it['price'] as num).toInt();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('شراء ${it['name_ar']}'),
          content: Text('السعر $price كوين. رصيدك $coins.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لا')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('اشتري')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      if (!demo) await _c.rpc('buy_item', params: {'p_item': id});
      await _load();
      _msg('اشتريت ✅ دوس عليه تاني عشان تفعّله');
    } catch (e) {
      _msg(e.toString().contains('insufficient') ? 'رصيدك مش كفاية، اشحن الأول' : 'مقدرناش نكمل الشراء');
    }
  }

  Widget _tab(String k, String t) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => kind = k),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: kind == k ? gold : card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: gold.withOpacity(.4)),
            ),
            child: Text(t, textAlign: TextAlign.center, style: TextStyle(color: kind == k ? Colors.black : Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      );

  Widget _thumb(Map it) {
    if (it['kind'] == 'bubble') {
      final cs = bubbleColors('${it['asset']}') ?? [Colors.grey, Colors.grey];
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(gradient: LinearGradient(colors: cs), borderRadius: BorderRadius.circular(16)),
        child: const Text('Hello~', style: TextStyle(fontWeight: FontWeight.bold)),
      );
    }
    return SizedBox(
      height: 110,
      child: Image.asset('assets/fx/${it['asset']}_t.png', fit: BoxFit.contain),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = [for (final i in items) if (i['kind'] == kind) i];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Row(children: [_tab('entrance', '🚀 مداخل'), const SizedBox(width: 10), _tab('bubble', '💬 فقاعات الشات')]),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : GridView.count(
                  crossAxisCount: 2,
                  padding: const EdgeInsets.all(14),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.82,
                  children: [
                    for (final it in list)
                      InkWell(
                        onTap: () => _tap(it),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: owned['${it['id']}'] == true ? gold : gold.withOpacity(.25), width: owned['${it['id']}'] == true ? 2 : 1),
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Expanded(child: Center(child: _thumb(it))),
                            Text('${it['name_ar']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            owned.containsKey('${it['id']}')
                                ? Text(owned['${it['id']}'] == true ? '✅ مفعّل' : 'مملوك · دوس للتفعيل', style: const TextStyle(color: Colors.greenAccent, fontSize: 12))
                                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    Text('${it['price']}', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.monetization_on, color: gold, size: 16),
                                  ]),
                          ]),
                        ),
                      ),
                  ],
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(color: card, border: Border(top: BorderSide(color: gold.withOpacity(.3)))),
          child: Row(children: [
            const Icon(Icons.monetization_on, color: gold),
            const SizedBox(width: 6),
            Text('$coins', style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RechargeScreen())).then((_) => _load()),
              child: const Text('شحن'),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Plays one entrance effect (animated image + its sound).
class FxEntrance extends StatefulWidget {
  final Map e;
  const FxEntrance({super.key, required this.e});
  @override
  State<FxEntrance> createState() => _FxEntranceState();
}

class _FxEntranceState extends State<FxEntrance> {
  final AudioPlayer _ap = AudioPlayer();
  @override
  void initState() {
    super.initState();
    final p = Map.from(widget.e['payload'] ?? {});
    _ap.play(AssetSource('fx/${p['fx']}.mp3')).catchError((_) {});
  }

  @override
  void dispose() {
    _ap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Map.from(widget.e['payload'] ?? {});
    final lv = ((p['vip'] ?? 0) as num).toInt();
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(children: [
          Positioned.fill(child: Image.asset('assets/fx/${p['fx']}.webp', fit: BoxFit.cover, gaplessPlayback: true)),
          Positioned(
            bottom: 140,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Colors.black.withOpacity(.65), borderRadius: BorderRadius.circular(18), border: Border.all(color: rankColor(lv))),
                child: Text('${widget.e['name']}  Lv$lv · ${rankName(lv)}', style: TextStyle(color: rankColor(lv), fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class FxPreview extends StatefulWidget {
  final String asset;
  const FxPreview({super.key, required this.asset});
  @override
  State<FxPreview> createState() => _FxPreviewState();
}

class _FxPreviewState extends State<FxPreview> {
  final AudioPlayer _ap = AudioPlayer();
  @override
  void initState() {
    super.initState();
    _ap.play(AssetSource('fx/${widget.asset}.mp3')).catchError((_) {});
  }

  @override
  void dispose() {
    _ap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Material(
          color: Colors.black87,
          child: Center(child: Image.asset('assets/fx/${widget.asset}.webp', fit: BoxFit.contain)),
        ),
      );
}
