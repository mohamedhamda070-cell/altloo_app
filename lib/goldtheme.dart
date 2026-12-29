import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Black & glossy-gold design system for altloo Eg.
/// Colours are sampled from the owner's reference screenshots.
class G {
  // base
  static const black = Color(0xFF0A0A0A); // page background
  static const card = Color(0xFF1A1A1A); // cards
  static const cardDeep = Color(0xFF101010);
  static const line = Color(0xFF2A2A2A);

  // gold family
  static const gold = Color(0xFFD4AF37);
  static const goldBright = Color(0xFFFFD700);
  static const goldHi = Color(0xFFFFF5D6); // white-gold highlight (text glow)
  static const goldMid = Color(0xFFEA9D11);
  static const goldSoft = Color(0xFFF1B539);
  static const bronze = Color(0xFFCD7F32);
  static const bronzeDark = Color(0xFF7A4A16);
  static const bronzeLight = Color(0xFFBA8D3A);

  // accents
  static const blue = Color(0xFF0B1E7A);
  static const blueDeep = Color(0xFF000C3C);
  static const blueEdge = Color(0xFF2B4BD8);
  static const purple = Color(0xFF090537);
  static const red = Color(0xFFE01F2D);
  static const green = Color(0xFF17C964);
  static const silver = Color(0xFFC9CDD6);

  static const goldGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldHi, goldBright, goldMid, bronze, goldBright, goldHi],
    stops: [0, .18, .42, .62, .84, 1],
  );

  // dark, polished metal: bright specular top-left, deep bronze body, dark reflection bottom-right
  static const metalGrad = LinearGradient(
    begin: Alignment(-0.75, -1),
    end: Alignment(0.75, 1),
    colors: [Color(0xFFFFF0B8), Color(0xFFD9A83C), Color(0xFF8A5A18), Color(0xFF3A2308), Color(0xFFB07C22), Color(0xFFF2D98A)],
    stops: [0, .16, .38, .62, .84, 1],
  );

  static const bronzeGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bronzeLight, bronzeDark, bronzeLight, bronze],
  );

  static const panelGrad = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF232323), Color(0xFF141414), Color(0xFF0C0C0C)],
    stops: [0, .45, 1],
  );

  static const blueGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B3AC9), blue, blueDeep],
  );

  static const vipGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE58A), goldBright, goldMid, Color(0xFF9C6A05)],
  );

  static List<BoxShadow> glow({Color color = gold, double blur = 18, double spread = 0, double opacity = .55}) => [
        BoxShadow(color: color.withOpacity(opacity), blurRadius: blur, spreadRadius: spread),
        BoxShadow(color: color.withOpacity(opacity * .45), blurRadius: blur * 2, spreadRadius: spread * 1.5),
      ];

  static TextStyle title(double s) => TextStyle(
        fontFamily: 'Cairo',
        fontSize: s,
        fontWeight: FontWeight.w800,
        color: goldHi,
        height: 1.25,
        shadows: [Shadow(color: gold.withOpacity(.85), blurRadius: 12)],
      );

  static const body = TextStyle(fontFamily: 'Cairo', color: Colors.white, fontWeight: FontWeight.w600);
  static const sub = TextStyle(fontFamily: 'Cairo', color: Color(0xFFBFBFBF), fontWeight: FontWeight.w500);
}

/// Soft smoke + gold sparkles over pure black.
class SmokeBackground extends StatelessWidget {
  final Widget child;
  final bool sparkles;
  const SmokeBackground({super.key, required this.child, this.sparkles = true});

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(center: Alignment(0, -.85), radius: 1.5, colors: [Color(0xFF1C1C1C), G.black]),
          ),
        ),
        CustomPaint(painter: _SmokePainter(sparkles: sparkles)),
        child,
      ]);
}

class _SmokePainter extends CustomPainter {
  final bool sparkles;
  _SmokePainter({this.sparkles = true});

  @override
  void paint(Canvas canvas, Size size) {
    // smoke swirls
    final smoke = Paint()
      ..shader = RadialGradient(colors: [Colors.white.withOpacity(.055), Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(size.width * .18, size.height * .12), radius: size.width * .75));
    canvas.drawRect(Offset.zero & size, smoke);

    final smoke2 = Paint()
      ..shader = RadialGradient(colors: [G.gold.withOpacity(.07), Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(size.width * .95, size.height * .55), radius: size.width * .6));
    canvas.drawRect(Offset.zero & size, smoke2);

    final smoke3 = Paint()
      ..shader = RadialGradient(colors: [Colors.white.withOpacity(.04), Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(size.width * .1, size.height * .92), radius: size.width * .7));
    canvas.drawRect(Offset.zero & size, smoke3);

    if (!sparkles) return;
    final rnd = math.Random(7);
    final p = Paint();
    for (var i = 0; i < 46; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = .6 + rnd.nextDouble() * 1.9;
      p.color = G.goldHi.withOpacity(.18 + rnd.nextDouble() * .5);
      p.maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.4);
      canvas.drawCircle(Offset(x, y), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SmokePainter old) => old.sparkles != sparkles;
}

/// Glossy 3D gold-bordered panel used for every card.
class GoldPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Gradient? fill;
  final bool glowOn;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  const GoldPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
    this.fill,
    this.glowOn = true,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    final content = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: fill ?? G.panelGrad,
        border: Border.all(color: Colors.transparent, width: 1.6),
        boxShadow: glowOn ? G.glow(blur: 14, opacity: .30) : null,
      ),
      child: Stack(children: [
        // gold hairline border painted with gradient
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: br,
                border: Border.all(color: Colors.transparent, width: 1.4),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: br,
                border: Border.all(color: G.gold.withOpacity(.55), width: 1.4),
              ),
            ),
          ),
        ),
        // top inner highlight (gloss)
        Positioned(
          left: radius * .6,
          right: radius * .6,
          top: 1,
          child: IgnorePointer(
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: LinearGradient(colors: [Colors.transparent, G.goldHi.withOpacity(.55), Colors.transparent]),
              ),
            ),
          ),
        ),
        Padding(padding: padding, child: child),
      ]),
    );
    if (onTap == null) return content;
    return InkWell(borderRadius: br, onTap: onTap, child: content);
  }
}

/// Avatar inside a multi-layer gold frame with optional crown.
class GoldAvatar extends StatelessWidget {
  final String? url;
  final double size;
  final bool crown;
  final IconData? fallbackIcon;
  /// Asset of a VIP frame drawn around the circle (empty = no frame).
  final String frame;
  const GoldAvatar({super.key, this.url, this.size = 76, this.crown = false, this.fallbackIcon, this.frame = ''});

  @override
  Widget build(BuildContext context) {
    // With a VIP frame on, the circle shrinks inside the frame so the ring's
    // transparent centre sits exactly on the picture.
    final bool framed = frame.isNotEmpty;
    final double s = framed ? size * 0.60 : size;
    final inner = s - 12;
    return SizedBox(
      width: framed ? size : size + 10,
      height: framed ? size : size + (crown ? 20 : 10),
      child: Stack(alignment: Alignment.center, children: [
        Container(
          width: s + 10,
          height: s + 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: G.metalGrad,
            boxShadow: [
              BoxShadow(color: G.goldBright.withOpacity(.45), blurRadius: 14, spreadRadius: 1),
              BoxShadow(color: Colors.black.withOpacity(.85), blurRadius: 8, offset: const Offset(0, 3)),
            ],
          ),
        ),
        Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: G.black,
            border: Border.all(color: G.bronzeDark, width: 2),
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: ClipOval(
                child: (url != null && url!.isNotEmpty)
                    ? Image.network(url!, width: inner, height: inner, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _fallback(inner))
                    : _fallback(inner),
              ),
            ),
          ),
        ),
        if (framed)
          Positioned.fill(
            child: IgnorePointer(child: Image.asset(frame, fit: BoxFit.contain)),
          ),
        if (crown)
          Positioned(
            top: 0,
            child: Icon(Icons.workspace_premium, size: size * .34, color: G.goldBright,
                shadows: [Shadow(color: G.gold.withOpacity(.9), blurRadius: 10)]),
          ),
      ]),
    );
  }

  Widget _fallback(double s) => Container(
        width: s,
        height: s,
        color: const Color(0xFF1E1E1E),
        child: Icon(fallbackIcon ?? Icons.person, color: G.gold, size: s * .55),
      );
}

/// Small pill badge (level / VIP / agency).
class GoldPill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color tint;
  const GoldPill({super.key, required this.text, this.icon, this.tint = G.blueEdge});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: [tint.withOpacity(.95), tint.withOpacity(.45)]),
          border: Border.all(color: G.goldBright.withOpacity(.9), width: 1.2),
          boxShadow: [BoxShadow(color: tint.withOpacity(.6), blurRadius: 8)],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: G.goldBright), const SizedBox(width: 3)],
          Text(text, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
      );
}

/// Icon inside a glowing gold rounded-square (design: silver icon, gold frame).
class GoldTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  const GoldTile({super.key, required this.icon, required this.label, this.onTap, this.size = 62});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * .28),
              gradient: G.goldGrad,
              boxShadow: G.glow(blur: 12, opacity: .55),
            ),
            padding: const EdgeInsets.all(3),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * .24),
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF242424), Color(0xFF0D0D0D)]),
                border: Border.all(color: G.bronzeDark, width: 1),
              ),
              child: Icon(icon, size: size * .46, color: G.silver,
                  shadows: [Shadow(color: Colors.white.withOpacity(.6), blurRadius: 6)]),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, fontWeight: FontWeight.w700, color: G.goldHi)),
        ]),
      );
}

/// Big glossy feature card (agency blue / VIP gold).
class FeatureCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool goldCard;
  final VoidCallback? onTap;
  final double height;
  const FeatureCard({super.key, required this.title, required this.icon, this.goldCard = false, this.onTap, this.height = 96});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: goldCard ? G.vipGrad : G.blueGrad,
            border: Border.all(color: goldCard ? G.goldHi.withOpacity(.9) : G.gold.withOpacity(.85), width: 1.6),
            boxShadow: [
              BoxShadow(color: (goldCard ? G.goldBright : G.blueEdge).withOpacity(.45), blurRadius: 18, spreadRadius: 1),
            ],
          ),
          child: Stack(children: [
            Positioned(
              left: 8,
              top: 6,
              child: Icon(icon, size: 46, color: goldCard ? const Color(0xFF1FBF5A) : G.goldBright,
                  shadows: [Shadow(color: (goldCard ? Colors.white : G.goldHi).withOpacity(.8), blurRadius: 12)]),
            ),
            Positioned(
              right: 14,
              top: 0,
              bottom: 0,
              child: Center(
                child: Text(title,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: goldCard ? const Color(0xFF3A2400) : Colors.white,
                      shadows: goldCard ? null : [Shadow(color: G.goldHi.withOpacity(.9), blurRadius: 10)],
                    )),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              top: 4,
              child: Container(height: 2, decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: LinearGradient(colors: [Colors.transparent, Colors.white.withOpacity(.55), Colors.transparent]),
              )),
            ),
          ]),
        ),
      );
}

/// Row of three stats with thin gold separators (profile design).
class StatTriple extends StatelessWidget {
  final String aLabel, aValue, bLabel, bValue, cLabel, cValue;
  const StatTriple({super.key, required this.aLabel, required this.aValue, required this.bLabel, required this.bValue, required this.cLabel, required this.cValue});

  @override
  Widget build(BuildContext context) => Row(children: [
        _cell(aValue, aLabel),
        _sep(),
        _cell(bValue, bLabel),
        _sep(),
        _cell(cValue, cLabel),
      ]);

  Widget _sep() => Container(width: 1, height: 34, color: G.gold.withOpacity(.35));

  Widget _cell(String v, String l) => Expanded(
        child: Column(children: [
          Text(v, style: const TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w800, color: G.goldHi,
              shadows: [Shadow(color: G.gold, blurRadius: 10)])),
          const SizedBox(height: 2),
          Text(l, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFCFCFCF))),
        ]),
      );
}


/// Heavy 3D metallic frame: polished gold border with a diagonal sheen,
/// deep drop shadow and an inner gloss. Wraps any content.
class MetalCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final Gradient? fill;
  final EdgeInsets padding;
  final bool sheen;
  const MetalCard({
    super.key,
    required this.child,
    this.radius = 18,
    this.fill,
    this.padding = EdgeInsets.zero,
    this.sheen = true,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: G.metalGrad,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.9), blurRadius: 24, offset: const Offset(0, 12)),
          BoxShadow(color: G.goldBright.withOpacity(.30), blurRadius: 18, spreadRadius: 1),
        ],
      ),
      padding: const EdgeInsets.all(3.2),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 3.2),
        child: Stack(children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius - 3.2),
                gradient: fill ?? G.panelGrad,
              ),
            ),
          ),
          Positioned.fill(child: IgnorePointer(child: Padding(padding: padding, child: child))),
          if (sheen)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius - 3.2),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white.withOpacity(.24), Colors.white.withOpacity(.05), Colors.transparent, Colors.black.withOpacity(.30)],
                      stops: const [0, .28, .55, 1],
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
