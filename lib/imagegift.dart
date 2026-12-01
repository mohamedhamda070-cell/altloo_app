import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo, gold, card;

SupabaseClient get _c => Supabase.instance.client;

/// gift id -> image url, for gifts uploaded as pictures (icon 'img').
final Map<String, String> giftImg = {};

Future<void> loadGiftImages() async {
  try {
    final r = await _c.from('gifts').select('id,image_url').eq('icon', 'img');
    for (final x in r) {
      if (x['image_url'] != null) giftImg['${x['id']}'] = '${x['image_url']}';
    }
  } catch (_) {}
}

/// Shows a picture gift the same way the built-in emoji gifts are shown.
Widget giftPicture(String url, double size) =>
    Image.network(url, width: size, height: size, fit: BoxFit.contain, errorBuilder: (_, __, ___) => Text('🎁', style: TextStyle(fontSize: size * .8)));

/// Removes the white background connected to the image border and returns a transparent PNG.
Future<Uint8List> removeWhiteBackground(Uint8List src) async {
  var codec = await ui.instantiateImageCodec(src);
  var img = (await codec.getNextFrame()).image;
  if (img.width > 512 || img.height > 512) {
    final big = img.width >= img.height;
    codec = await ui.instantiateImageCodec(src, targetWidth: big ? 512 : null, targetHeight: big ? null : 512);
    img = (await codec.getNextFrame()).image;
  }
  final w = img.width, h = img.height;
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  final px = Uint8List.fromList(bd!.buffer.asUint8List());
  bool white(int i) => px[i * 4] >= 232 && px[i * 4 + 1] >= 232 && px[i * 4 + 2] >= 232 || px[i * 4 + 3] < 8;
  final bg = Uint8List(w * h);
  final q = Queue<int>();
  void push(int i) {
    if (bg[i] == 0 && white(i)) {
      bg[i] = 1;
      q.add(i);
    }
  }

  for (var x = 0; x < w; x++) {
    push(x);
    push((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    push(y * w);
    push(y * w + w - 1);
  }
  while (q.isNotEmpty) {
    final i = q.removeFirst();
    final x = i % w, y = i ~/ w;
    if (x > 0) push(i - 1);
    if (x < w - 1) push(i + 1);
    if (y > 0) push(i - w);
    if (y < h - 1) push(i + w);
  }
  for (var i = 0; i < w * h; i++) {
    if (bg[i] == 1) {
      px[i * 4 + 3] = 0;
    }
  }
  // soften the edge: light pixels touching the removed area become semi-transparent
  for (var i = 0; i < w * h; i++) {
    if (bg[i] == 1) continue;
    final x = i % w, y = i ~/ w;
    final near = (x > 0 && bg[i - 1] == 1) || (x < w - 1 && bg[i + 1] == 1) || (y > 0 && bg[i - w] == 1) || (y < h - 1 && bg[i + w] == 1);
    if (!near) continue;
    final m = [px[i * 4], px[i * 4 + 1], px[i * 4 + 2]].reduce((a, b) => a < b ? a : b);
    if (m > 190) px[i * 4 + 3] = (((255 - m) / 65) * 255).clamp(0, 255).round();
  }
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, c.complete);
  final out = await c.future;
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

/// Admin section: upload a picture; the white background is removed automatically.
class ImageGiftSection extends StatefulWidget {
  const ImageGiftSection({super.key});
  @override
  State<ImageGiftSection> createState() => _ImageGiftSectionState();
}

class _ImageGiftSectionState extends State<ImageGiftSection> {
  final name = TextEditingController();
  final price = TextEditingController(text: '1000');
  Uint8List? png;
  bool busy = false;
  bool lucky = false;
  String msg = '';
  List<Map> items = [];

  @override
  void initState() {
    super.initState();
    if (!demo) {
      _load();
    } else {
      items = [
        for (final e in [['cola', 'كولا V7', 50], ['koshary', 'كشري', 2000], ['mosque2', 'الجامع الذهبي', 100]])
          {'id': e[0], 'name_ar': e[1], 'price_coins': e[2], 'image_url': 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/gifts/ig_${e[0]}.png'}
      ];
    }
  }

  Future<void> _load() async {
    try {
      final r = await _c.from('gifts').select('id,name_ar,price_coins,image_url').eq('icon', 'img').eq('active', true).order('sort_order');
      if (mounted) setState(() => items = [for (final x in r) Map.from(x)]);
    } catch (_) {}
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return;
    setState(() {
      busy = true;
      msg = 'جاري شيل الخلفية البيضا...';
    });
    try {
      final out = await removeWhiteBackground(await x.readAsBytes());
      setState(() {
        png = out;
        busy = false;
        msg = '';
      });
    } catch (_) {
      setState(() {
        busy = false;
        msg = 'مقدرتش أقرأ الصورة';
      });
    }
  }

  Future<void> _upload() async {
    final n = name.text.trim();
    final p = int.tryParse(price.text.trim()) ?? 0;
    if (png == null || n.isEmpty || p < 1 || p > 1000000) {
      setState(() => msg = 'اختار صورة واكتب الاسم والسعر');
      return;
    }
    if (demo) return;
    setState(() {
      busy = true;
      msg = 'جاري الرفع...';
    });
    try {
      final path = '${_c.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.png';
      await _c.storage.from('giftraw').uploadBinary(path, png!, fileOptions: const FileOptions(contentType: 'image/png'));
      final url = _c.storage.from('giftraw').getPublicUrl(path);
      await _c.rpc('admin_add_image_gift', params: {'p_name': n, 'p_price': p, 'p_url': url, 'p_lucky': lucky});
      name.clear();
      setState(() {
        png = null;
        busy = false;
        msg = 'اترفعت ✅ وظهرت في قائمة الهدايا';
      });
      _load();
    } catch (_) {
      setState(() {
        busy = false;
        msg = 'حصل خطأ في الرفع';
      });
    }
  }

  Future<void> _del(String id) async {
    if (demo) return;
    try {
      await _c.rpc('admin_delete_image_gift', params: {'p_gid': id});
    } catch (_) {}
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('صور هدية مخصصة', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('ارفع صورة بخلفية بيضا. بنشيل الأبيض لوحده وتظهر زي باقي الهدايا بالظبط.', style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 10),
      Row(children: [
        OutlinedButton.icon(onPressed: busy ? null : _pick, icon: const Icon(Icons.image, color: gold), label: Text(png == null ? 'اختار الصورة' : 'غيّر الصورة')),
        const SizedBox(width: 12),
        if (png != null)
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(.4))),
            child: Padding(padding: const EdgeInsets.all(6), child: Image.memory(png!, fit: BoxFit.contain)),
          ),
      ]),
      const SizedBox(height: 10),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الهدية')),
      const SizedBox(height: 10),
      TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر بالكوينز')),
      SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: gold, title: const Text('هدية حظ (مضاعفة)'), subtitle: const Text('لو مقفولة تبقى هدية ثابتة'), value: lucky, onChanged: (v) => setState(() => lucky = v)),
      const SizedBox(height: 6),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
        onPressed: busy ? null : _upload,
        child: Text(busy ? '...' : 'رفع هدية الصورة', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(msg, style: const TextStyle(color: gold))),
      const SizedBox(height: 12),
      for (final g in items)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(.3))),
          child: ListTile(
            leading: giftPicture('${g['image_url']}', 40),
            title: Text('${g['name_ar']}'),
            subtitle: Text('${g['price_coins']} كوينز'),
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _del('${g['id']}')),
          ),
        ),
      const Divider(height: 30),
      const Text('هدية فيديو', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
    ]);
  }
}
