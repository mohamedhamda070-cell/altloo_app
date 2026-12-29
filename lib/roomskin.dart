import 'package:flutter/material.dart';

import 'goldtheme.dart';
import 'throne.dart';

/// New default room skin: two rows of five mics over a gold throne, a left
/// rail (bonus banner, rocket, game) and the bottom action bar.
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
              _railBtn(const Icon(Icons.card_giftcard, color: Color(0xFFFFD24A), size: 24), onBanner),
              _railBtn(const Icon(Icons.rocket_launch, color: Color(0xFFBFE3FF), size: 24), onRocket),
              _railBtn(const Icon(Icons.sports_esports, color: Color(0xFFFF9BD1), size: 24), onGame),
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
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [Color(0xFF3A2A10), Color(0xFF0B0805)]),
                border: Border.all(color: G.goldBright.withOpacity(.85), width: 1.6),
                boxShadow: [BoxShadow(color: G.goldBright.withOpacity(.55), blurRadius: 18, spreadRadius: 1)],
              ),
              padding: const EdgeInsets.all(5),
              child: Image.asset('assets/gift3d.png', fit: BoxFit.contain),
            ),
          ),
        ]),
      ),
    ]);
  }
}
