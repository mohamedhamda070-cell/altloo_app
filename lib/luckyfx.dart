import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'luckysfx_assets.dart';

const Color _goldHi = Color(0xFFFFE9A8);
const Color _gold = Color(0xFFE8B84A);

/// Short sounds for the luck gift: a whoosh when the gift flies, a coin sound
/// when the win lands, and a bigger celebration at the top multiplier.
class LuckySfx {
  static final AudioPlayer _p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
  static Future<void> play(String name) async {
    try {
      final b64 = name == 'whoosh'
          ? kSfxWhoosh
          : name == 'coin'
              ? kSfxCoin
              : kSfxWin;
      await _p.stop();
      await _p.play(BytesSource(Uint8List.fromList(base64Decode(b64)), mimeType: 'audio/mpeg'), volume: 1.0);
    } catch (_) {}
  }

  static void whoosh() => play('whoosh');
  static void coin() => play('coin');
  static void win() => play('win');
}

/// The gift itself flying up from the bottom of the screen before it splits to
/// the mic seats.
class GiftLaunchFx extends StatelessWidget {
  final String emoji;
  final String? image;
  final String sender;
  const GiftLaunchFx({super.key, required this.emoji, this.image, this.sender = ''});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) {
            final sc = .5 + .9 * t;
            return Align(
              alignment: Alignment(0, 1.0 - 1.5 * t),
              child: Opacity(
                opacity: (1 - (t - .8) / .2).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: sc,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [_gold.withOpacity(.55), Colors.transparent]),
                    ),
                    child: _art(72),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _art(double s) {
    if (image != null && image!.isNotEmpty) {
      return Image.network(image!, width: s, height: s, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Text(emoji, style: TextStyle(fontSize: s * .8)));
    }
    return Text(emoji, style: TextStyle(fontSize: s * .8, shadows: const [Shadow(color: Colors.amber, blurRadius: 30)]));
  }
}

/// The copy that lands on one mic seat: grows, glows gold with small stars, then
/// fades out. Every occupied seat shows one at the same moment.
class SeatBurstFx extends StatefulWidget {
  final String emoji;
  final String? image;
  final double size;
  const SeatBurstFx({super.key, required this.emoji, this.image, this.size = 46});

  @override
  State<SeatBurstFx> createState() => _SeatBurstFxState();
}

class _SeatBurstFxState extends State<SeatBurstFx> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final grow = t < .35 ? (.6 + 1.1 * (t / .35)) : 1.7;
          final fade = t < .6 ? 1.0 : (1 - (t - .6) / .4).clamp(0.0, 1.0);
          return Opacity(
            opacity: fade,
            child: SizedBox(
              width: widget.size * 2,
              height: widget.size * 2,
              child: Stack(alignment: Alignment.center, children: [
                // gold glow
                Container(
                  width: widget.size * 1.7,
                  height: widget.size * 1.7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [_gold.withOpacity(.75 * fade), Colors.transparent]),
                    boxShadow: [BoxShadow(color: _gold.withOpacity(.8 * fade), blurRadius: 26, spreadRadius: 6)],
                  ),
                ),
                // small stars around it
                for (var i = 0; i < 6; i++)
                  Transform.translate(
                    offset: Offset(
                      math.cos((i / 6) * 2 * math.pi) * widget.size * (.55 + .35 * t),
                      math.sin((i / 6) * 2 * math.pi) * widget.size * (.55 + .35 * t),
                    ),
                    child: Icon(Icons.star, size: 10 + 6 * (1 - t), color: _goldHi.withOpacity(fade)),
                  ),
                Transform.scale(scale: grow, child: _art(widget.size)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _art(double s) {
    if (widget.image != null && widget.image!.isNotEmpty) {
      return Image.network(widget.image!, width: s, height: s, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Text(widget.emoji, style: TextStyle(fontSize: s * .8)));
    }
    return Text(widget.emoji, style: TextStyle(fontSize: s * .8, shadows: const [Shadow(color: Colors.amber, blurRadius: 24)]));
  }
}

/// Round shiny gold Combo button under the mics on the left.
class ComboButton extends StatelessWidget {
  final int combo;
  final VoidCallback onTap;
  const ComboButton({super.key, required this.combo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 74,
        height: 74,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFFFF7D0), Color(0xFFFFD24A), Color(0xFFB07A12)]),
          border: Border.all(color: const Color(0xFFFFF3C4), width: 2),
          boxShadow: [BoxShadow(color: _gold.withOpacity(.85), blurRadius: 22, spreadRadius: 3)],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('Combo', style: TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF3A2606))),
          Text('${combo}x', style: const TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF5A3A06))),
        ]),
      ),
    );
  }
}

/// Red shiny WIN bar on the left; it grows with the amount won.
class WinBar extends StatelessWidget {
  final int amount;
  const WinBar({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    final h = (54 + (amount.clamp(0, 20000) / 20000) * 190).toDouble();
    return Container(
      width: 44,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFFFF5A5A), Color(0xFFD10F0F), Color(0xFF6B0505)]),
        border: Border.all(color: const Color(0xFFFFD9A0), width: 1.6),
        boxShadow: [BoxShadow(color: const Color(0xFFFF3B3B).withOpacity(.8), blurRadius: 18, spreadRadius: 2)],
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Padding(padding: EdgeInsets.only(top: 8), child: Text('WIN', style: TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white))),
        RotatedBox(
          quarterTurns: 3,
          child: Text(_fmt(amount), style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFFFF0B0))),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  static String _fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
}

/// Top-centre multiplier shields. 5x costs 100 coins, 10x costs 200; nothing
/// above 10x is offered.
class MultiplierShields extends StatelessWidget {
  final int reached;
  const MultiplierShields({super.key, this.reached = 0});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _shield('5x', 100, reached >= 5, const Color(0xFF1B6FD9)),
      const SizedBox(width: 8),
      _shield('10x', 200, reached >= 10, const Color(0xFFB3122B)),
    ]);
  }

  Widget _shield(String label, int coins, bool on, Color tint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: on ? [const Color(0xFFFFF7D0), tint, const Color(0xFF5A3A06)] : [const Color(0xFF3A2A12), const Color(0xFF140E07)]),
        border: Border.all(color: on ? const Color(0xFFFFF3C4) : _gold.withOpacity(.5), width: 1.4),
        boxShadow: [BoxShadow(color: (on ? tint : _gold).withOpacity(.7), blurRadius: on ? 16 : 6)],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)),
        Text('$coins', style: const TextStyle(fontFamily: 'Cairo', fontSize: 10, color: Color(0xFFFFE9A8))),
      ]),
    );
  }
}

/// Gold congratulations banner shown under the mic seats at the top multiplier.
class CongratsBanner extends StatelessWidget {
  final String name;
  final int mult;
  const CongratsBanner({super.key, required this.name, this.mult = 10});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(colors: [Color(0xFF7A4A08), Color(0xFFFFD36B), Color(0xFF7A4A08)]),
          border: Border.all(color: const Color(0xFFFFF0B0), width: 1.6),
          boxShadow: [BoxShadow(color: _gold.withOpacity(.8), blurRadius: 24, spreadRadius: 2)],
        ),
        child: Text(
          'تهانينا ل$name! حصل على $mult أضعاف من خلال هدايا الحظ',
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFF3A2606)),
        ),
      ),
    );
  }
}
