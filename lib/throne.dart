import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'goldtheme.dart';

/// Our own throne art: a 3D rendered gold throne with black quilted leather
/// (assets/throne.png). The painter below is only a fallback if the asset is
/// missing.
class Throne extends StatelessWidget {
  final double height;
  const Throne({super.key, this.height = 300});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: height * .74,
        child: Image.asset(
          'assets/throne.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          errorBuilder: (c, e, st) => CustomPaint(painter: _ThronePainter()),
        ),
      );
}

class _ThronePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    const goldA = Color(0xFFF6E0A6);
    const goldB = Color(0xFFC79A3E);
    const goldC = Color(0xFF6B4710);
    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [goldA, goldB, goldC, goldB, goldA],
        stops: [0, .28, .6, .82, 1],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final goldLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFFFEFC4).withOpacity(.85);
    final leather = Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1C1610), Color(0xFF070605)]).createShader(Rect.fromLTWH(0, 0, w, h));
    final shadow = Paint()
      ..color = Colors.black.withOpacity(.75)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);

    // floor pool
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, h * .965), width: w * 1.15, height: h * .10),
        Paint()..color = const Color(0xFFE8B84A).withOpacity(.10));
    // halo behind the chair
    canvas.drawCircle(Offset(w * .5, h * .34), w * .46,
        Paint()..color = const Color(0xFFE8B84A).withOpacity(.10)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34));

    // ── crown
    final crownBase = h * .115;
    final crown = Path()
      ..moveTo(w * .36, crownBase)
      ..lineTo(w * .40, h * .035)
      ..lineTo(w * .46, crownBase - h * .028)
      ..lineTo(w * .50, h * .012)
      ..lineTo(w * .54, crownBase - h * .028)
      ..lineTo(w * .60, h * .035)
      ..lineTo(w * .64, crownBase)
      ..close();
    canvas.drawPath(crown, gold);
    canvas.drawPath(crown, goldLine);
    for (final dx in [.40, .50, .60]) {
      canvas.drawCircle(Offset(w * dx, h * (dx == .50 ? .022 : .042)), w * .012, Paint()..color = const Color(0xFFFFF6DA));
    }

    // ── back frame
    final back = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * .22, h * .10, w * .56, h * .55),
      topLeft: Radius.circular(w * .26),
      topRight: Radius.circular(w * .26),
      bottomLeft: const Radius.circular(10),
      bottomRight: const Radius.circular(10),
    );
    canvas.drawRRect(back.shift(const Offset(0, 8)), shadow);
    canvas.drawRRect(back, gold);
    canvas.drawRRect(back, goldLine);

    // ── leather back with diamond quilting
    final inner = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * .275, h * .155, w * .45, h * .45),
      topLeft: Radius.circular(w * .21),
      topRight: Radius.circular(w * .21),
    );
    canvas.drawRRect(inner, leather);
    final q = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFE8B84A).withOpacity(.22);
    canvas.save();
    canvas.clipRRect(inner);
    for (var i = -6; i < 8; i++) {
      final x = w * (.30 + i * .06);
      canvas.drawLine(Offset(x, h * .15), Offset(x + w * .14, h * .62), q);
      canvas.drawLine(Offset(x, h * .62), Offset(x + w * .14, h * .15), q);
    }
    canvas.restore();
    final stud = Paint()..color = const Color(0xFFE8B84A).withOpacity(.55);
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 3; c++) {
        canvas.drawCircle(Offset(w * (.36 + c * .14) + (r.isOdd ? w * .035 : 0), h * (.24 + r * .095)), w * .011, stud);
      }
    }

    // ── armrests with a lion-head hint
    for (final dx in [w * .10, w * .78]) {
      final arm = RRect.fromRectAndRadius(Rect.fromLTWH(dx, h * .52, w * .12, h * .22), Radius.circular(w * .05));
      canvas.drawRRect(arm.shift(const Offset(0, 5)), shadow);
      canvas.drawRRect(arm, gold);
      canvas.drawRRect(arm, goldLine);
      final hc = Offset(dx + w * .06, h * .515);
      final mane = Paint()
        ..color = const Color(0xFFF6E0A6).withOpacity(.85)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        canvas.drawLine(hc + Offset(math.cos(a), math.sin(a)) * (w * .048),
            hc + Offset(math.cos(a), math.sin(a)) * (w * .062), mane);
      }
      canvas.drawCircle(hc, w * .052, gold);
      canvas.drawCircle(hc, w * .052, goldLine);
      final dark = Paint()..color = const Color(0xFF120E09).withOpacity(.85);
      canvas.drawCircle(hc.translate(-w * .015, -w * .006), w * .007, dark);
      canvas.drawCircle(hc.translate(w * .015, -w * .006), w * .007, dark);
      canvas.drawCircle(hc.translate(0, w * .014), w * .006, dark);
    }

    // ── seat cushion
    final seatRect = Rect.fromLTWH(w * .205, h * .705, w * .59, h * .085);
    final seat = RRect.fromRectAndRadius(seatRect, Radius.circular(w * .03));
    canvas.drawRRect(seat.shift(const Offset(0, 4)), shadow);
    canvas.drawRRect(seat, gold);
    canvas.drawRRect(seat, goldLine);
    final seatTop = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .225, h * .712, w * .55, h * .038), Radius.circular(w * .019));
    canvas.drawRRect(seatTop, leather);
    canvas.drawRRect(seatTop, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFE8B84A).withOpacity(.55));

    // ── front skirt
    final skirt = Path()
      ..moveTo(w * .28, h * .80)
      ..quadraticBezierTo(w * .5, h * .90, w * .72, h * .80)
      ..lineTo(w * .72, h * .835)
      ..quadraticBezierTo(w * .5, h * .935, w * .28, h * .835)
      ..close();
    canvas.drawPath(skirt, gold);
    canvas.drawPath(skirt, goldLine);

    // ── cabriole legs
    for (final dx in [w * .285, w * .63]) {
      final leg = Path()
        ..moveTo(dx, h * .80)
        ..lineTo(dx + w * .085, h * .80)
        ..cubicTo(dx + w * .10, h * .88, dx + w * .12, h * .90, dx + w * .085, h * .925)
        ..cubicTo(dx + w * .07, h * .945, dx + w * .045, h * .95, dx + w * .035, h * .962)
        ..lineTo(dx + w * .005, h * .962)
        ..cubicTo(dx + w * .02, h * .925, dx + w * .01, h * .90, dx, h * .87)
        ..close();
      canvas.drawPath(leg.shift(const Offset(0, 5)), shadow);
      canvas.drawPath(leg, gold);
      canvas.drawPath(leg, goldLine);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gold ornamented ring used for every mic seat.
class MicRing extends StatelessWidget {
  final Widget? child;
  final bool filled;
  final bool muted;
  final double size;
  const MicRing({super.key, this.child, this.filled = false, this.muted = false, this.size = 62});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [Color(0xFF221A10), Color(0xFF080604)]),
            border: Border.all(color: const Color(0xFFE8B84A).withOpacity(.95), width: 2),
            boxShadow: [
              BoxShadow(color: const Color(0xFFE8B84A).withOpacity(filled ? .45 : .22), blurRadius: 14),
              BoxShadow(color: Colors.black.withOpacity(.8), blurRadius: 6, offset: const Offset(0, 3)),
            ],
          ),
        ),
        // outer ornament dashes
        CustomPaint(size: Size(size, size), painter: _RingPainter()),
        ClipOval(
          child: SizedBox(
            width: size * .74,
            height: size * .74,
            child: child ??
                Center(
                  child: Icon(muted ? Icons.mic_off : Icons.mic,
                      color: const Color(0xFFF3D489), size: size * .34),
                ),
          ),
        ),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2 - 1;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFFFFE7A8).withOpacity(.85);
    canvas.drawCircle(c, r - 3, p);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final o = Offset(c.dx + math.cos(a) * (r - 1), c.dy + math.sin(a) * (r - 1));
      canvas.drawCircle(o, 1.8, Paint()..color = const Color(0xFFFFF3CE));
    }
    canvas.drawCircle(c, r - 7, Paint()..color = G.gold.withOpacity(.10));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
