import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo, gold;

/// Cards the owner adds from the control panel; users see them on the home
/// screen when the app opens. Stored server-side in the app flag
/// `home_cards` (JSON list of {u: image url, t: title, on: visible}), so
/// changing them needs no new build.
Future<List<Map>> loadHomeCards() async {
  if (demo) {
    return [
      {'u': '', 'a': 'assets/vip/vip1.png', 't': 'عرض الأسبوع · ٤٥٬٠٠٠', 'on': true, 'where': 'big'},
      {'u': '', 'a': 'assets/vip/vip3.png', 't': 'شحن مضاعف · ١٢٬٣٠٠', 'on': true, 'where': 'big'},
      {'u': '', 'a': 'assets/vip/vip5.png', 't': 'هدية مجانية · ٨٬٩٠٠', 'on': true, 'where': 'big'},
      {'u': '', 'a': 'assets/vip/vip2.png', 't': 'بطولة النجوم · ٣٢٠', 'on': true, 'where': 'grid'},
      {'u': '', 'a': 'assets/vip/vip4.png', 't': 'كأس الأسبوع · ١٤٨', 'on': true, 'where': 'grid'},
      {'u': '', 'a': 'assets/vip/vip6.png', 't': 'دعم فوري · ٩٦', 'on': true, 'where': 'grid'},
    ];
  }
  try {
    final v = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'home_cards'});
    final s = v?.toString() ?? '';
    if (s.isEmpty || s == 'null') return [];
    final raw = jsonDecode(s) as List;
    return [
      for (final e in raw)
        if (e is Map) {'u': '${e['u'] ?? ''}', 't': '${e['t'] ?? ''}', 'on': e['on'] != false}
    ];
  } catch (_) {
    return [];
  }
}

Future<void> saveHomeCards(List<Map> list) async {
  if (demo) return;
  await Supabase.instance.client.rpc('admin_flag_set', params: {'p_key': 'home_cards', 'p_value': jsonEncode(list)});
}

/// Home cards exactly like Mohamed's reference: a swipeable row with one big
/// gold-framed card in the centre and the neighbours peeking at both sides, a
/// small label row under it, then a two-column grid of smaller cards.
class HomeCardsStrip extends StatefulWidget {
  const HomeCardsStrip({super.key});
  @override
  State<HomeCardsStrip> createState() => _HomeCardsStripState();
}

class _HomeCardsStripState extends State<HomeCardsStrip> {
  List<Map> big = [];
  List<Map> grid = [];
  int i = 0;
  final PageController _pc = PageController(viewportFraction: .72);
  bool closed = false;

  @override
  void initState() {
    super.initState();
    loadHomeCards().then((v) {
      final live = v.where((c) => c['on'] != false).toList();
      if (mounted) {
        setState(() {
          big = live.where((c) => '${c['where'] ?? 'big'}' == 'big').toList();
          grid = live.where((c) => '${c['where'] ?? 'big'}' == 'grid').toList();
        });
      }
    });
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Widget _card(Map c, double w, double h, {bool big = false}) {
    final url = '${c['u'] ?? ''}';
    final asset = '${c['a'] ?? ''}';
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: gold, width: big ? 2.4 : 1.8),
          boxShadow: [BoxShadow(color: gold.withOpacity(big ? .55 : .32), blurRadius: big ? 20 : 10)],
          gradient: const LinearGradient(colors: [Color(0xFF3A2A12), Color(0xFF120C06)]),
          image: asset.isNotEmpty
              ? DecorationImage(image: AssetImage(asset), fit: BoxFit.cover)
              : (url.isEmpty ? null : DecorationImage(image: NetworkImage(url), fit: BoxFit.cover)),
        ),
      ),
      const SizedBox(height: 5),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.star, color: Color(0xFFFFD24A), size: 12),
        const SizedBox(width: 4),
        Flexible(
          child: Text('${c['t'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontFamily: 'Cairo',
                  color: const Color(0xFFFFE9A8),
                  fontWeight: FontWeight.w800,
                  fontSize: big ? 12.5 : 11)),
        ),
      ]),
    ]);
  }

  Widget _gridCard(Map c) {
    final url = '${c['u'] ?? ''}';
    final asset = '${c['a'] ?? ''}';
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold, width: 1.8),
        boxShadow: [BoxShadow(color: gold.withOpacity(.32), blurRadius: 10)],
        gradient: const LinearGradient(colors: [Color(0xFF3A2A12), Color(0xFF120C06)]),
        image: asset.isNotEmpty
            ? DecorationImage(image: AssetImage(asset), fit: BoxFit.cover)
            : (url.isEmpty ? null : DecorationImage(image: NetworkImage(url), fit: BoxFit.cover)),
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xCC000000)]),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
          ),
          child: Row(children: [
            const Icon(Icons.star, color: Color(0xFFFFD24A), size: 11),
            const SizedBox(width: 3),
            Expanded(
              child: Text('${c['t'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Cairo', color: Color(0xFFFFE9A8), fontWeight: FontWeight.w800, fontSize: 11)),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if ((big.isEmpty && grid.isEmpty) || closed) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (big.isNotEmpty)
        SizedBox(
          height: 210,
          child: Stack(children: [
            PageView.builder(
              controller: _pc,
              itemCount: big.length,
              onPageChanged: (k) => setState(() => i = k),
              itemBuilder: (_, k) {
                final on = k == i;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                  child: Center(child: _card(big[k], double.infinity, on ? 178 : 156, big: true)),
                );
              },
            ),
            Positioned(
              left: 6,
              top: 14,
              child: InkWell(
                onTap: () => setState(() => closed = true),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withOpacity(.6), border: Border.all(color: gold, width: 1.2)),
                  child: const Icon(Icons.close, color: Color(0xFFFFE9A8), size: 17),
                ),
              ),
            ),
          ]),
        ),
      if (grid.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: .95,
            children: [for (final c in grid) _gridCard(c)],
          ),
        ),
    ]);
  }
}

/// Control-panel section: add, retitle, reorder, hide and delete the cards.
class HomeCardsAdmin extends StatefulWidget {
  const HomeCardsAdmin({super.key});
  @override
  State<HomeCardsAdmin> createState() => _HomeCardsAdminState();
}

class _HomeCardsAdminState extends State<HomeCardsAdmin> {
  List<Map> cards = [];
  String msg = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await loadHomeCards();
    if (mounted) setState(() => cards = v);
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      await saveHomeCards(cards);
      if (mounted) setState(() => msg = 'اتحفظ');
    } catch (_) {
      if (mounted) setState(() => msg = 'الحفظ فشل');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _add() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1080, imageQuality: 85);
    if (x == null) return;
    setState(() => busy = true);
    var url = '';
    try {
      final bytes = await x.readAsBytes();
      final path = 'card_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final st = Supabase.instance.client.storage.from('banners');
      await st.uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
      url = st.getPublicUrl(path);
    } catch (_) {
      if (mounted) setState(() { msg = 'الصورة ماترفعتش'; busy = false; });
      return;
    }
    await _retitle(url);
  }

  String where = 'big';

  Future<void> _retitle(String url, [int? at]) async {
    final ctl = TextEditingController(text: at == null ? '' : '${cards[at]['t'] ?? ''}');
    final t = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('عنوان البطاقة'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: ctl, autofocus: true, decoration: const InputDecoration(hintText: 'مثال: عرض الأسبوع')),
          const SizedBox(height: 12),
          if (at == null)
            Row(children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('الكروسل الكبير'),
                  selected: where == 'big',
                  onSelected: (_) => setState(() => where = 'big'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('الشبكة الصغيرة'),
                  selected: where == 'grid',
                  onSelected: (_) => setState(() => where = 'grid'),
                ),
              ),
            ]),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text.trim()), child: const Text('تمام')),
        ],
      ),
    );
    if (t == null) {
      setState(() => busy = false);
      return;
    }
    if (at == null) {
      cards.add({'u': url, 't': t, 'on': true, 'where': where});
    } else {
      cards[at]['t'] = t;
    }
    await _save();
  }

  void _move(int i, int d) {
    final j = i + d;
    if (j < 0 || j >= cards.length) return;
    final c = cards.removeAt(i);
    cards.insert(j, c);
    _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بطاقات الرئيسية')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: busy ? null : _add,
        backgroundColor: gold,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_photo_alternate),
        label: const Text('بطاقة جديدة'),
      ),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('البطاقات دي بتظهر للمستخدم أول ما يفتح التطبيق في الرئيسية، بالترتيب اللي هنا.',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
        ),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(msg, style: const TextStyle(color: gold))),
        if (cards.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('مفيش بطاقات لسه', style: TextStyle(color: Colors.white54)))),
        for (var i = 0; i < cards.length; i++)
          Card(
            child: ListTile(
              leading: Container(
                width: 64,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: gold.withOpacity(.5)),
                  color: const Color(0xFF2A1E10),
                  image: '${cards[i]['u'] ?? ''}'.isEmpty ? null : DecorationImage(image: NetworkImage('${cards[i]['u']}'), fit: BoxFit.cover),
                ),
              ),
              title: Text('${cards[i]['t'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${cards[i]['on'] == false ? 'مخفية' : 'ظاهرة'} · ${'${cards[i]['where'] ?? 'big'}' == 'grid' ? 'شبكة' : 'كروسل'}'),
              onTap: () => _retitle('${cards[i]['u']}', i),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.arrow_upward, size: 20), onPressed: i == 0 ? null : () => _move(i, -1)),
                IconButton(icon: const Icon(Icons.arrow_downward, size: 20), onPressed: i == cards.length - 1 ? null : () => _move(i, 1)),
                IconButton(
                  icon: Icon(cards[i]['on'] == false ? Icons.visibility_off : Icons.visibility, size: 20),
                  onPressed: () { setState(() => cards[i]['on'] = cards[i]['on'] == false); _save(); },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () { setState(() => cards.removeAt(i)); _save(); },
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}
