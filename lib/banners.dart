import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'goldtheme.dart';
import 'main.dart' show demo, gold, card, redBanner;

class BannerItem {
  final String id, title, subtitle;
  final String? imageUrl;
  final bool active;
  BannerItem(this.id, this.title, this.subtitle, this.imageUrl, this.active);
}

Future<List<BannerItem>> loadBanners() async {
  if (demo) {
    return [
      BannerItem('1', 'نجم الأسبوع', 'اشترك الآن وكسب جوايز', null, true),
      BannerItem('2', 'غرفة جديدة', 'سهرة الشلة بتبدأ الليلة', null, true),
    ];
  }
  try {
    final r = await Supabase.instance.client
        .from('banners')
        .select('id,title,subtitle,image_url,active')
        .order('sort_order');
    return [
      for (final x in r)
        BannerItem(x['id'], x['title'] ?? '', x['subtitle'] ?? '', x['image_url'], x['active'] == true)
    ];
  } catch (_) {
    return [];
  }
}

class BannerCarousel extends StatefulWidget {
  final double height;
  final bool showEmpty;
  const BannerCarousel({super.key, this.height = 130, this.showEmpty = false});
  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  List<BannerItem> items = [];
  final pc = PageController();
  Timer? t;
  int i = 0;

  @override
  void initState() {
    super.initState();
    loadBanners().then((v) {
      if (mounted) setState(() => items = v.where((b) => b.active).toList());
    });
    t = Timer.periodic(const Duration(seconds: 4), (_) {
      if (items.length < 2 || !pc.hasClients) return;
      pc.animateToPage((i + 1) % items.length, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    pc.dispose();
    super.dispose();
  }

  Widget _one(BannerItem b) => MetalCard(
        radius: 18,
        fill: const LinearGradient(colors: [redBanner, Color(0xFF4A1010)]),
        child: Container(
        decoration: b.imageUrl == null ? null : BoxDecoration(image: DecorationImage(image: NetworkImage(b.imageUrl!), fit: BoxFit.cover)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        alignment: Alignment.centerRight,
        child: (b.title.isEmpty && b.subtitle.isEmpty)
            ? null
            : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (b.title.isNotEmpty)
                  Text(b.title, style: TextStyle(fontSize: widget.height > 80 ? 22 : 15, fontWeight: FontWeight.bold, color: gold, shadows: const [Shadow(blurRadius: 6, color: Colors.black)])),
                if (b.subtitle.isNotEmpty)
                  Text(b.subtitle, style: const TextStyle(color: Colors.white, fontSize: 13, shadows: [Shadow(blurRadius: 6, color: Colors.black)])),
              ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      if (!widget.showEmpty) return const SizedBox.shrink();
      return Container(
        height: widget.height,
        margin: const EdgeInsets.only(bottom: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(.3))),
        child: const Text('مفيش بانرات. ضيف من حسابي > البانرات', style: TextStyle(color: Colors.white54)),
      );
    }
    return Container(
      height: widget.height,
      margin: const EdgeInsets.only(bottom: 12),
      child: PageView(controller: pc, onPageChanged: (v) => i = v, children: [for (final b in items) _one(b)]),
    );
  }
}

class BannersScreen extends StatefulWidget {
  const BannersScreen({super.key});
  @override
  State<BannersScreen> createState() => _BannersScreenState();
}

class _BannersScreenState extends State<BannersScreen> {
  List<BannerItem> items = [];
  String msg = '';
  bool roomBanner = false;
  bool roomRocket = false;
  List<String> smallBanners = [];
  bool flagBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await loadBanners();
    if (mounted) setState(() => items = v);
    if (demo) return;
    try {
      final f = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_banner'});
      if (mounted) setState(() => roomBanner = (f == '1' || f == 1 || f == true));
      final r = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_rocket'});
      if (mounted) setState(() => roomRocket = (r == '1' || r == 1 || r == true));
    } catch (_) {}
    try {
      final v = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_small_banners'});
      final str = v?.toString() ?? '';
      if (str.isNotEmpty && str != 'null') {
        final raw = jsonDecode(str) as List;
        final list = <String>[
          for (final e in raw)
            if (e is String) e else if (e is Map && (e['u'] ?? '') != '') '${e['u']}'
        ];
        if (mounted) setState(() => smallBanners = list);
      }
    } catch (_) {}
  }

  Future<void> _toggleRocket(bool v) async {
    setState(() { roomRocket = v; flagBusy = true; });
    if (demo) { setState(() => flagBusy = false); return; }
    try {
      await Supabase.instance.client.rpc('admin_flag_set', params: {'p_key': 'room_rocket', 'p_value': v ? '1' : '0'});
      if (mounted) setState(() => msg = v ? 'الصاروخ اتفعّل' : 'الصاروخ بقى «قريبًا»');
    } catch (_) {
      if (mounted) setState(() { roomRocket = !v; msg = 'الحفظ فشل'; });
    }
    if (mounted) setState(() => flagBusy = false);
  }

  Future<void> _toggleRoomBanner(bool v) async {
    setState(() { roomBanner = v; flagBusy = true; });
    if (demo) { setState(() => flagBusy = false); return; }
    try {
      await Supabase.instance.client.rpc('admin_flag_set', params: {'p_key': 'room_banner', 'p_value': v ? '1' : '0'});
      if (mounted) setState(() => msg = v ? 'بانر الغرفة ظاهر' : 'بانر الغرفة اتشال');
    } catch (_) {
      if (mounted) setState(() { roomBanner = !v; msg = 'الحفظ فشل'; });
    }
    if (mounted) setState(() => flagBusy = false);
  }

  Future<void> _saveSmall(List<String> list) async {
    if (mounted) setState(() => smallBanners = list);
    if (demo) return;
    try {
      await Supabase.instance.client.rpc('admin_flag_set',
          params: {'p_key': 'room_small_banners', 'p_value': jsonEncode(list)});
      if (mounted) setState(() => msg = 'بانر الغرفة الصغير اتحفظ');
    } catch (_) {
      if (mounted) setState(() => msg = 'الحفظ فشل');
    }
  }

  Future<void> _addSmall() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 720, imageQuality: 85);
    if (x == null) return;
    if (mounted) setState(() => msg = 'بيرفع الصورة…');
    try {
      final bytes = await x.readAsBytes();
      final path = 'small_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final st = Supabase.instance.client.storage.from('banners');
      await st.uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
      final url = st.getPublicUrl(path);
      await _saveSmall([...smallBanners, url]);
    } catch (_) {
      if (mounted) setState(() => msg = 'الصورة ماترفعتش. جرب تاني.');
    }
  }

  Future<void> _delSmall(String url) async {
    await _saveSmall([for (final u in smallBanners) if (u != url) u]);
  }

  Future<void> _edit(BannerItem? b) async {
    final title = TextEditingController(text: b?.title ?? '');
    final sub = TextEditingController(text: b?.subtitle ?? '');
    String? url = b?.imageUrl;
    bool active = b?.active ?? true;
    bool busy = false;
    String err = '';
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: const Color(0xFF1B1109),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(b == null ? 'بانر جديد' : 'تعديل البانر', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: gold)),
              const SizedBox(height: 12),
              InkWell(
                onTap: busy
                    ? null
                    : () async {
                        final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
                        if (x == null) return;
                        set(() => busy = true);
                        try {
                          final bytes = await x.readAsBytes();
                          final path = '${DateTime.now().millisecondsSinceEpoch}.jpg';
                          final st = Supabase.instance.client.storage.from('banners');
                          await st.uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
                          url = st.getPublicUrl(path);
                          err = '';
                        } catch (_) {
                          err = 'الصورة ماترفعتش. جرب تاني.';
                        }
                        set(() => busy = false);
                      },
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: gold.withOpacity(.5)),
                    image: url == null ? null : DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover),
                  ),
                  alignment: Alignment.center,
                  child: busy
                      ? const CircularProgressIndicator()
                      : url == null
                          ? const Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_photo_alternate, color: gold, size: 36), Text('اختار صورة من الموبايل')])
                          : null,
                ),
              ),
              const SizedBox(height: 10),
              TextField(controller: title, decoration: const InputDecoration(hintText: 'العنوان (اختياري)', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: sub, decoration: const InputDecoration(hintText: 'سطر تحته (اختياري)', border: OutlineInputBorder())),
              SwitchListTile(value: active, onChanged: (v) => set(() => active = v), title: const Text('ظاهر للناس')),
              if (err.isNotEmpty) Text(err, style: const TextStyle(color: Colors.redAccent)),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        try {
                          await Supabase.instance.client.rpc('admin_save_banner', params: {
                            'p_id': b?.id,
                            'p_title': title.text.trim(),
                            'p_subtitle': sub.text.trim(),
                            'p_image_url': url,
                            'p_active': active,
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (_) {
                          set(() => err = 'حصل خطأ. جرب تاني.');
                        }
                      },
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                child: const Text('حفظ', style: TextStyle(fontSize: 17)),
              ),
            ]),
          ),
        ),
      ),
    );
    _load();
  }

  Future<void> _del(BannerItem b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تمسح البانر ده؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('لأ')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('امسح')),
        ],
      ),
    );
    if (ok != true || demo) return;
    try {
      await Supabase.instance.client.rpc('admin_delete_banner', params: {'p_id': b.id});
    } catch (_) {}
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البانرات')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(null),
        backgroundColor: gold,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('بانر جديد'),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: SwitchListTile(
                  value: roomBanner,
                  onChanged: flagBusy ? null : _toggleRoomBanner,
                  activeThumbColor: gold,
                  title: const Text('بانر الغرفة (تحت المايكات)'),
                  subtitle: Text(roomBanner ? 'ظاهر جوه الغرفة' : 'متشال من الغرفة'),
                  secondary: const Icon(Icons.view_carousel),
                ),
              ),
              Card(
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.wallpaper),
                    title: const Text('بانر صغير الغرفة'),
                    subtitle: Text(smallBanners.isEmpty
                        ? 'مفيش بانر مخصص — الغرفة بتعرض الشكل الافتراضي'
                        : '${smallBanners.length} بانر — بيظهروا في الرِيل الشمال جوه الغرفة'),
                    trailing: IconButton(icon: const Icon(Icons.add_photo_alternate), onPressed: _addSmall),
                  ),
                  for (final u in smallBanners)
                    ListTile(
                      dense: true,
                      leading: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: gold.withOpacity(.4)),
                          image: DecorationImage(image: NetworkImage(u), fit: BoxFit.cover),
                        ),
                      ),
                      title: const Text('بانر صغير'),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delSmall(u)),
                    ),
                ]),
              ),
              Card(
                child: SwitchListTile(
                  value: roomRocket,
                  onChanged: flagBusy ? null : _toggleRocket,
                  activeThumbColor: gold,
                  title: const Text('صاروخ الغرفة شغّال'),
                  subtitle: Text(roomRocket ? 'يفتح شاشة الصاروخ' : 'ظاهر «قريبًا» ومقفول'),
                  secondary: const Icon(Icons.rocket_launch),
                ),
              ),
              if (msg.isNotEmpty)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(msg, style: const TextStyle(color: gold))),
              if (items.isEmpty)
                const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('مفيش بانرات لسه', style: TextStyle(color: Colors.white54)))),
              ...[
              for (final b in items)
                Card(
                  child: ListTile(
                    leading: Container(
                      width: 64,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: redBanner,
                        image: b.imageUrl == null ? null : DecorationImage(image: NetworkImage(b.imageUrl!), fit: BoxFit.cover),
                      ),
                    ),
                    title: Text(b.title.isEmpty ? '(من غير عنوان)' : b.title),
                    subtitle: Text(b.active ? 'ظاهر' : 'مخفي'),
                    onTap: () => _edit(b),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _del(b)),
                  ),
                ),
              ],
            ]),
    );
  }
}
