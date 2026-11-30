import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'main.dart' show gold;

/// Avatar circle with an optional VIP frame (levels 1 to 8) drawn over it.
class VipAvatar extends StatefulWidget {
  final String name;
  final String? url;
  final int level;
  final double size;
  final bool speaking;
  const VipAvatar({super.key, required this.name, this.url, this.level = 0, this.size = 70, this.speaking = false});
  @override
  State<VipAvatar> createState() => _VipAvatarState();
}

class _VipAvatarState extends State<VipAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void initState() {
    super.initState();
    if (widget.speaking) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant VipAvatar old) {
    super.didUpdateWidget(old);
    if (widget.speaking && !_c.isAnimating) _c.repeat();
    if (!widget.speaking && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name, url = widget.url, size = widget.size, speaking = widget.speaking;
    final lv = widget.level.clamp(0, 8);
    final d = lv > 0 ? size * 0.56 : size * 0.8;
    final cy = lv > 0 ? size * 0.46 : size * 0.5;
    final avatar = Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gold,
        border: Border.all(color: speaking ? Colors.greenAccent : Colors.transparent, width: speaking ? 3 : 0),
        image: url != null && url!.isNotEmpty ? DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover) : null,
      ),
      alignment: Alignment.center,
      child: url != null && url!.isNotEmpty
          ? null
          : Text(name.isEmpty ? '?' : name.characters.first, style: TextStyle(color: Colors.black, fontSize: d * 0.45, fontWeight: FontWeight.bold)),
    );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        if (speaking)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) => CustomPaint(painter: _RipplePainter(_c.value, cy, d)),
              ),
            ),
          ),
        Positioned(left: (size - d) / 2, top: cy - d / 2, child: avatar),
        if (lv > 0) Positioned.fill(child: IgnorePointer(child: Image.asset('assets/vip/vip$lv.png', fit: BoxFit.contain))),
      ]),
    );
  }
}


class _RipplePainter extends CustomPainter {
  final double t, cy, d;
  _RipplePainter(this.t, this.cy, this.d);
  @override
  void paint(Canvas c, Size size) {
    for (final off in [0.0, 0.5]) {
      final v = (t + off) % 1.0;
      final r = d / 2 + v * d * 0.45;
      c.drawCircle(Offset(size.width / 2, cy), r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.greenAccent.withOpacity((1 - v) * .8));
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter o) => o.t != t;
}

/// Three little bars that bounce while someone talks.
class SpeakingBars extends StatefulWidget {
  const SpeakingBars({super.key});
  @override
  State<SpeakingBars> createState() => _SpeakingBarsState();
}

class _SpeakingBarsState extends State<SpeakingBars> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (int i = 0; i < 4; i++)
          Container(
            width: 3, margin: const EdgeInsets.symmetric(horizontal: 1),
            height: 4 + 10 * (0.5 + 0.5 * math.sin((_c.value * 2 * math.pi) + i * 1.3)),
            decoration: BoxDecoration(color: Colors.greenAccent, borderRadius: BorderRadius.circular(2)),
          ),
      ]),
    );
  }
}
