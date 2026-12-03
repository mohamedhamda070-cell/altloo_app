import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'imagegift.dart';
import 'main.dart' show demo, gold, card;

SupabaseClient get _c => Supabase.instance.client;

/// Admin screen: upload a green-screen video as a custom gift.
class CustomGiftsScreen extends StatefulWidget {
  const CustomGiftsScreen({super.key});
  @override
  State<CustomGiftsScreen> createState() => _CustomGiftsScreenState();
}

class _CustomGiftsScreenState extends State<CustomGiftsScreen> {
  List<Map> items = [];
  final name = TextEditingController();
  final price = TextEditingController(text: '50000');
  XFile? video;
  bool busy = false;
  String msg = '';
  Timer? t;

  @override
  void initState() {
    super.initState();
    if (demo) {
      items = [
        {'gift_id': 'cg_1', 'name': 'أسد ذهبي', 'price': 50000, 'status': 'ready'},
        {'gift_id': 'cg_2', 'name': 'صاروخ', 'price': 50000, 'status': 'pending'},
      ];
      return;
    }
    _load();
    t = Timer.periodic(const Duration(seconds: 8), (_) => _load());
  }

  @override
  void dispose() {
    t?.cancel();
    name.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _c.from('custom_gifts').select('gift_id,status,err,created_at').neq('status', 'deleted').order('created_at', ascending: false);
      final ids = [for (final x in r) x['gift_id']];
      final g = ids.isEmpty ? [] : await _c.from('gifts').select('id,name_ar,price_coins').inFilter('id', ids);
      final byId = {for (final x in g) x['id']: x};
      if (!mounted) return;
      setState(() => items = [
            for (final x in r)
              {'gift_id': x['gift_id'], 'status': x['status'], 'err': x['err'], 'name': byId[x['gift_id']]?['name_ar'] ?? '', 'price': byId[x['gift_id']]?['price_coins'] ?? 0}
          ]);
    } catch (_) {}
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 10));
    if (x != null) setState(() => video = x);
  }

  Future<void> _upload() async {
    final n = name.text.trim();
    final p = int.tryParse(price.text.trim()) ?? 0;
    if (video == null || n.isEmpty || p < 1 || p > 1000000) {
      setState(() => msg = 'اختار فيديو واكتب الاسم والسعر (1 إلى 1,000,000)');
      return;
    }
    if (demo) return;
    setState(() {
      busy = true;
      msg = 'جاري الرفع...';
    });
    try {
      final bytes = await video!.readAsBytes();
      if (bytes.length > 25 * 1024 * 1024) {
        setState(() {
          busy = false;
          msg = 'الفيديو أكبر من 25 ميجا';
        });
        return;
      }
      final path = '${_c.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.mp4';
      await _c.storage.from('giftraw').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'video/mp4'));
      final url = _c.storage.from('giftraw').getPublicUrl(path);
      await _c.rpc('admin_add_custom_gift', params: {'p_name': n, 'p_price': p, 'p_raw': url});
      name.clear();
      setState(() {
        video = null;
        busy = false;
        msg = 'اترفع ✅ بيتعالج دلوقتي (دقيقة تقريباً) وبعدها يظهر عند الكل.';
      });
      _load();
    } catch (e) {
      setState(() {
        busy = false;
        msg = 'حصل خطأ في الرفع';
      });
    }
  }

  Future<void> _act(String fn, String gid) async {
    if (demo) return;
    try {
      await _c.rpc(fn, params: {'p_gid': gid});
    } catch (_) {}
    _load();
  }

  String _st(String s) => s == 'ready' ? 'جاهزة ✅' : s == 'failed' ? 'فشلت ❌' : 'بتتعالج... ⏳';

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('هدايا مخصصة')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const ImageGiftSection(),
          const Text('ارفع فيديو بخلفية خضراء (لحد 10 ثواني). بنشيل الأخضر ونحتفظ بالصوت، وتظهر الهدية عند الكل من غير تحديث.', style: TextStyle(color: Colors.white70, height: 1.5)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: busy ? null : _pick,
            icon: const Icon(Icons.video_library, color: gold),
            label: Text(video == null ? 'اختار الفيديو' : 'تم اختيار فيديو ✅'),
          ),
          const SizedBox(height: 10),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الهدية')),
          const SizedBox(height: 10),
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر بالكوينز')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: busy ? null : _upload,
            child: Text(busy ? '...' : 'رفع الهدية', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(msg, style: const TextStyle(color: gold))),
          const SizedBox(height: 22),
          const Text('الهدايا المرفوعة', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final g in items)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(.3))),
              child: ListTile(
                leading: const Text('🎬', style: TextStyle(fontSize: 26)),
                title: Text('${g['name']}'),
                subtitle: Text('${g['price']} كوينز • ${_st('${g['status']}')}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (g['status'] == 'failed') IconButton(icon: const Icon(Icons.refresh, color: gold), onPressed: () => _act('admin_retry_custom_gift', '${g['gift_id']}')),
                  IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _act('admin_delete_custom_gift', '${g['gift_id']}')),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

final Map<String, Map> _mediaCache = {};

/// Plays the keyed clip (transparent animated image + sound) over the room.
class CustomGiftFx extends StatefulWidget {
  final String giftId;
  final String? demoUrl;
  const CustomGiftFx({super.key, required this.giftId, this.demoUrl});
  @override
  State<CustomGiftFx> createState() => _CustomGiftFxState();
}

class _CustomGiftFxState extends State<CustomGiftFx> {
  final AudioPlayer _ap = AudioPlayer();
  Map? media;
  bool started = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var m = widget.demoUrl == null ? _mediaCache[widget.giftId] : <String, dynamic>{'webp_url': widget.demoUrl, 'audio_url': ''};
    if (m == null) {
      try {
        final r = await _c.from('custom_gifts').select('webp_url,audio_url').eq('gift_id', widget.giftId).eq('status', 'ready').maybeSingle();
        if (r != null) {
          m = Map.from(r);
          _mediaCache[widget.giftId] = m;
        }
      } catch (_) {}
    }
    if (mounted) setState(() => media = m);
  }

  void _startAudio() {
    if (started) return;
    started = true;
    final a = media?['audio_url'];
    if (a is String && a.isNotEmpty) _ap.play(UrlSource(a)).catchError((_) {});
  }

  @override
  void dispose() {
    _ap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = media?['webp_url'];
    if (w is! String) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: Image.network(
          w,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          frameBuilder: (ctx, child, frame, sync) {
            if (frame != null) WidgetsBinding.instance.addPostFrameCallback((_) => _startAudio());
            return child;
          },
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
