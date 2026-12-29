import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'goldtheme.dart';
import 'main.dart' show demo;
import 'throne.dart';

/// New default room skin: two rows of five mics over a gold throne, a left
/// rail (bonus banner, rocket, game) and the bottom action bar.
/// Small room banner shown in the left rail. Reads the admin section
/// «بانر صغير الغرفة» (flag room_small_banners) and falls back to our art.
class RoomSmallBanner extends StatefulWidget {
  final VoidCallback onTap;
  const RoomSmallBanner({super.key, required this.onTap});
  @override
  State<RoomSmallBanner> createState() => _RoomSmallBannerState();
}

class _RoomSmallBannerState extends State<RoomSmallBanner> {
  List<String> urls = [];
  int i = 0;
  Timer? t;

  @override
  void initState() {
    super.initState();
    if (!demo) _load();
  }

  Future<void> _load() async {
    try {
      final v = await Supabase.instance.client.rpc('app_flag_get', params: {'p_key': 'room_small_banners'});
      final s = v?.toString() ?? '';
      if (s.isEmpty || s == 'null') return;
      final raw = jsonDecode(s) as List;
      final list = <String>[
        for (final e in raw)
          if (e is String) e else if (e is Map && (e['u'] ?? '') != '') '${e['u']}'
      ];
      if (!mounted || list.isEmpty) return;
      setState(() => urls = list);
      if (list.length > 1) {
        t = Timer.periodic(const Duration(seconds: 4), (_) {
          if (mounted) setState(() => i = (i + 1) % urls.length);
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Widget _art() => urls.isEmpty
      ? Image.asset('assets/rail_bonus.png', width: 58, height: 56, fit: BoxFit.contain)
      : ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(urls[i], width: 58, height: 56, fit: BoxFit.cover,
              errorBuilder: (c, e, s) => Image.asset('assets/rail_bonus.png', width: 58, height: 56, fit: BoxFit.contain)),
        );

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _art(),
          if (urls.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var k = 0; k < urls.length && k < 5; k++)
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: k == i ? Colors.white : Colors.white38),
                  ),
              ]),
            ),
        ]),
      );
}

class RoomSkin extends StatelessWidget {
  final String title;
  final String sub;
  final int trophy;
  final List<Widget> mics;
  final Widget? panel;
  final VoidCallback onPower, onBack, onSpeakerTop, onSearch;
  final VoidCallback onBanner, onRocket, onGame;
  final VoidCallback onGift, onTools, onDms, onEmoji, onSpeaker;
  final TextEditingController chat;
  final VoidCallback onSend;
  const RoomSkin({
    super.key,
    required this.title,
    required this.sub,
    required this.trophy,
    required this.mics,
    required this.panel,
    required this.onPower,
    required this.onBack,
    required this.onSpeakerTop,
    required this.onSearch,
    required this.onBanner,
    required this.onRocket,
    required this.onGame,
    required this.onGift,
    required this.onTools,
    required this.onDms,
    required this.onEmoji,
    required this.onSpeaker,
    required this.chat,
    required this.onSend,
  });

  Widget _topBtn(IconData ic, VoidCallback f, {Color color = const Color(0xFFE8B84A)}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Padding(padding: const EdgeInsets.all(7), child: Icon(ic, color: color, size: 22)),
      );

  Widget _railImg(String path, double w, double h, VoidCallback f) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(path, width: w, height: h, fit: BoxFit.contain),
      );

  Widget _railBtn(Widget child, VoidCallback f) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 52,
          height: 52,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [Color(0xFF2A1E10), Color(0xFF0D0A06)]),
            border: Border.all(color: G.gold.withOpacity(.75), width: 1.2),
            boxShadow: [BoxShadow(color: G.gold.withOpacity(.28), blurRadius: 12)],
          ),
          child: Center(child: child),
        ),
      );

  Widget _barBtn(IconData ic, VoidCallback f, {double size = 26}) => InkWell(
        onTap: f,
        customBorder: const CircleBorder(),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), child: Icon(ic, color: const Color(0xFFE8B84A), size: size)),
      );

  @override
  Widget build(BuildContext context) {
    final rowA = mics.take(5).toList();
    final rowB = mics.length > 5 ? mics.skip(5).take(5).toList() : <Widget>[];
    return Column(children: [
      // ── top bar: power / back / speaker … owner + id + search
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 8, 0),
        child: Row(children: [
          _topBtn(Icons.power_settings_new, onPower),
          _topBtn(Icons.shortcut, onBack),
          _topBtn(Icons.volume_off, onSpeakerTop),
          const Spacer(),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.workspace_premium, color: Color(0xFFFFD24A), size: 18),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFFFFE9A8))),
                ),
              ]),
              Text(sub,
                  maxLines: 1,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFCFCFCF))),
            ]),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onSearch,
            customBorder: const CircleBorder(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [Color(0xFF2A1E10), Color(0xFF0D0A06)]),
                border: Border.all(color: G.gold, width: 1.4),
              ),
              child: const Icon(Icons.search, color: Color(0xFFFFE9A8), size: 20),
            ),
          ),
        ]),
      ),
      // ── trophy counter
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 14, 0),
        child: Row(children: [
          const Spacer(),
          Text('$trophy', style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFFFE9A8))),
          const SizedBox(width: 4),
          const Icon(Icons.emoji_events, color: Color(0xFFE8B84A), size: 20),
          const SizedBox(width: 3),
          const Icon(Icons.chevron_left, color: Color(0xFFE8B84A), size: 18),
        ]),
      ),
      // ── mics
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
        child: Column(children: [
          Row(children: [for (final m in rowA) Expanded(child: Center(child: m))]),
          const SizedBox(height: 4),
          if (rowB.isNotEmpty) Row(children: [for (final m in rowB) Expanded(child: Center(child: m))]),
        ]),
      ),
      // ── throne + rail + panels
      Expanded(
        child: Stack(children: [
          Positioned.fill(child: Center(child: LayoutBuilder(builder: (c, bx) => Throne(height: bx.maxHeight * .92)))),
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              RoomSmallBanner(onTap: onBanner),
              const SizedBox(height: 10),
              _railImg('assets/rail_rocket.png', 32, 66, onRocket),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: onRocket,
                child: Image.asset('assets/rail_bar.png', width: 52, height: 6, fit: BoxFit.fill),
              ),
              const SizedBox(height: 12),
              _railImg('assets/rail_game.png', 60, 36, onGame),
            ]),
          ),
          if (panel != null) Positioned.fill(child: panel!),
        ]),
      ),
      // ── bottom bar
      Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0x00000000), Color(0xCC000000)]),
          border: Border(top: BorderSide(color: G.gold.withOpacity(.25), width: 1)),
        ),
        child: Row(children: [
          _barBtn(Icons.volume_up, onSpeaker),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Colors.black.withOpacity(.55),
                border: Border.all(color: G.gold.withOpacity(.45), width: 1),
              ),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: chat,
                    onSubmitted: (_) => onSend(),
                    textInputAction: TextInputAction.send,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: Colors.white),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'قل مرحباً~',
                      hintStyle: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: Color(0xFF9A9A9A)),
                    ),
                  ),
                ),
                InkWell(onTap: onEmoji, child: const Icon(Icons.emoji_emotions_outlined, color: Color(0xFFE8B84A), size: 20)),
              ]),
            ),
          ),
          _barBtn(Icons.mail_outline, onDms),
          _barBtn(Icons.grid_view_rounded, onTools),
          InkWell(
            onTap: onGift,
            customBorder: const CircleBorder(),
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: G.goldBright.withOpacity(.45), blurRadius: 16, spreadRadius: 1)],
              ),
              child: Image.asset('assets/gift_btn.png', fit: BoxFit.contain),
            ),
          ),
        ]),
      ),
    ]);
  }
}
