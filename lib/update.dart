import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import 'main.dart' show buildNum, gold, card;

const apkUrl = 'https://github.com/mohamedhamda070-cell/altloo_app/releases/download/latest/altloo-eg.apk';

/// Returns the latest published build number, or null if unknown.
Future<int?> latestBuild() async {
  try {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    final r = await (await c.getUrl(Uri.parse('https://api.github.com/repos/mohamedhamda070-cell/altloo_app/releases/tags/latest'))).close();
    final body = jsonDecode(await r.transform(utf8.decoder).join()) as Map;
    final m = RegExp(r'#(\d+)').firstMatch((body['body'] ?? '') as String);
    return m == null ? null : int.parse(m.group(1)!);
  } catch (_) {
    return null;
  }
}

bool _asked = false;

/// Opens the in-app update screen.
void openUpdate(BuildContext ctx) {
  Navigator.of(ctx, rootNavigator: true).push(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => const UpdateScreen(),
  ));
}

/// Full-screen update: the APK downloads inside the app with a real percentage,
/// then the Android installer opens over it. The new version installs on top of
/// the old one, so the account and the data stay.
class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key, this.forcedPct});
  final double? forcedPct;
  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  double pct = 2;
  bool done = false;
  bool running = false;
  bool opened = false;
  String? err;
  String filePath = '';
  String mb = '';

  bool get _canInstall => !kIsWeb && Platform.isAndroid;

  /// The preview build shows the same install button a phone shows.
  bool get _showInstall => _canInstall || widget.forcedPct != null;

  @override
  void initState() {
    super.initState();
    if (widget.forcedPct != null) {
      pct = widget.forcedPct!.clamp(2, 100);
      done = pct >= 100;
      running = !done;
      return;
    }
    _go();
  }

  Future<void> _go() async {
    if (running) return;
    setState(() {
      running = true;
      err = null;
      done = false;
      opened = false;
      pct = 2;
    });
    if (!_canInstall) {
      for (var i = 2; i <= 100; i += 2) {
        await Future.delayed(const Duration(milliseconds: 110));
        if (!mounted) return;
        setState(() => pct = i.toDouble());
      }
      if (mounted) {
        setState(() {
          done = true;
          running = false;
        });
      }
      return;
    }
    try {
      final f = File('${Directory.systemTemp.path}/altloo_update.apk');
      if (await f.exists()) await f.delete();
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      final res = await (await c.getUrl(Uri.parse(apkUrl))).close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final total = res.contentLength;
      var got = 0;
      final sink = f.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        got += chunk.length;
        if (!mounted) {
          await sink.close();
          return;
        }
        final p = total > 0 ? (got * 100 / total) : 2.0;
        setState(() {
          pct = p.clamp(2, 100).toDouble();
          mb = '${(got / 1048576).toStringAsFixed(1)} / ${total > 0 ? (total / 1048576).toStringAsFixed(1) : '?'} م.ب';
        });
      }
      await sink.close();
      c.close();
      if (!mounted) return;
      setState(() {
        pct = 100;
        done = true;
        running = false;
        filePath = f.path;
      });
      _install();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        running = false;
        err = 'مقدرناش نحمّل التحديث. اتأكد من النت وجرب تاني.';
      });
    }
  }

  Future<void> _install() async {
    if (!_canInstall || opened) return;
    opened = true;
    try {
      await OpenFilex.open(filePath, type: 'application/vnd.android.package-archive');
    } catch (_) {
      if (mounted) setState(() => err = 'مقدرناش نفتح مثبّت أندرويد. افتح الملف من مدير الملفات.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pct.clamp(2, 100).toDouble();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF080604),
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('بعدين', style: TextStyle(color: Colors.white38, fontSize: 12)),
                ),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                                colors: [Color(0xFFFFF9DE), Color(0xFFFFD24A), Color(0xFFC98F22)]),
                            boxShadow: [BoxShadow(color: gold.withOpacity(.55), blurRadius: 26, spreadRadius: 2)],
                          ),
                          child: const Icon(Icons.system_update, size: 46, color: Color(0xFF241708)),
                        ),
                        const SizedBox(height: 18),
                        const Text('تحديث ألتلو',
                            style: TextStyle(fontFamily: 'Cairo', fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFFFFD700))),
                        const SizedBox(height: 6),
                        Text(
                          done ? 'التحديث اتحمّل وجاهز' : (running ? 'بيتحمّل التحديث جوه التطبيق' : 'استنى لحظة...'),
                          style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: Colors.white70),
                        ),
                        const SizedBox(height: 26),
                        Text('${p.toStringAsFixed(0)}%',
                            style: const TextStyle(fontFamily: 'Cairo', fontSize: 58, fontWeight: FontWeight.w900, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(mb.isEmpty ? (done ? 'خلص' : 'من غير ما تخرج من التطبيق') : mb,
                            style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white38)),
                        const SizedBox(height: 22),
                        if (done && _showInstall)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: const Color(0xFF241708), padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14)),
                            onPressed: _install,
                            icon: const Icon(Icons.download_done, size: 20),
                            label: const Text('ثبّت التحديث', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
                          ),
                        if (done && !_showInstall)
                          const Text('التثبيت على أندرويد بس', style: TextStyle(fontFamily: 'Cairo', fontSize: 12, color: Colors.white38)),
                        if (err != null) ...[
                          const SizedBox(height: 12),
                          Text(err!, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: Color(0xFFFF8A80))),
                          const SizedBox(height: 8),
                          TextButton(onPressed: _go, child: const Text('جرب تاني', style: TextStyle(color: gold))),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: p / 100,
                        minHeight: 7,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(gold),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(children: [
                      Text(mb.isEmpty ? 'تحميل' : mb, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white38)),
                      const Spacer(),
                      Text('${p.toStringAsFixed(0)}%', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Color(0xFFFFD700), fontWeight: FontWeight.w700)),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UpdateBell extends StatefulWidget {
  const UpdateBell({super.key});
  @override
  State<UpdateBell> createState() => _UpdateBellState();
}

class _UpdateBellState extends State<UpdateBell> {
  bool has = false;
  @override
  void initState() {
    super.initState();
    final upd = Uri.base.queryParameters['upd'];
    if (upd != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => UpdateScreen(forcedPct: double.tryParse(upd) ?? 42),
        ));
      });
      return;
    }
    latestBuild().then((v) {
      if (!mounted) return;
      if (v != null && v > buildNum) {
        setState(() => has = true);
        if (!_asked) {
          _asked = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            openUpdate(context);
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Stack(clipBehavior: Clip.none, children: [
        const Icon(Icons.notifications_outlined, color: gold),
        if (has) Positioned(right: -2, top: -2, child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle))),
      ]),
      onPressed: () => showModalBottomSheet(
        context: context,
        backgroundColor: card,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(has ? 'فيه تحديث جديد للتطبيق' : 'مفيش إشعارات جديدة. التطبيق على آخر نسخة', style: const TextStyle(fontSize: 16)),
            if (has) ...[
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                onPressed: () {
                  Navigator.pop(context);
                  openUpdate(context);
                },
                child: const Text('حدّث دلوقتي'),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
