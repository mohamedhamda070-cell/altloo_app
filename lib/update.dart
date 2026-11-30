import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
    latestBuild().then((v) {
      if (mounted && v != null && v > buildNum) {
        setState(() => has = true);
        if (!_asked) {
          _asked = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            showDialog(
              context: context,
              builder: (ctx) => Directionality(
                textDirection: TextDirection.rtl,
                child: AlertDialog(
                  title: const Text('فيه تحديث جديد 🎉'),
                  content: const Text('نزّل النسخة الجديدة وثبّتها فوق القديمة، بياناتك وحسابك بيفضلوا زي ما هما.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بعدين')),
                    FilledButton(onPressed: () { Navigator.pop(ctx); launchUrl(Uri.parse(apkUrl), mode: LaunchMode.externalApplication); }, child: const Text('حدّث دلوقتي')),
                  ],
                ),
              ),
            );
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
                onPressed: () => launchUrl(Uri.parse(apkUrl), mode: LaunchMode.externalApplication),
                child: const Text('نزّل التحديث'),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
