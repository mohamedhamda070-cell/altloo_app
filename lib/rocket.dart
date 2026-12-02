import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo, gold;

/// Rocket art for the room rocket feature.
///
/// The drawing below is our own. If the owner sends his original image files,
/// drop them in as assets/rocket/lv1.png .. lv5.png and they are used instead
/// automatically (no code change needed).
class RocketArt extends StatelessWidget {
  final int level;
  final double size;
  final bool flame;
  const RocketArt({super.key, required this.level, this.size = 120, this.flame = true});

  @override
  Widget build(BuildContext context) {
    final lv = level.clamp(1, 5);
    return Image.asset(
      'assets/rocket/lv$lv.png',
      width: size,
      height: size * 1.4,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => CustomPaint(
        size: Size(size, size * 1.4),
        painter: RocketPainter(level: lv, flame: flame),
      ),
    );
  }
}

class RocketPainter extends CustomPainter {
  final int level;
  final bool flame;
  RocketPainter({required this.level, this.flame = true});

  static const colors = <int, List<Color>>{
    1: [Color(0xFFC98A4B), Color(0xFF6B3F14)],
    2: [Color(0xFFFFD36B), Color(0xFFB97F1A)],
    3: [Color(0xFFE85454), Color(0xFF8E1F1F)],
    4: [Color(0xFFB57BFF), Color(0xFF5E2B97)],
    5: [Color(0xFF5BA8FF), Color(0xFF1D4E8E)],
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 140);
    final cs = colors[level.clamp(1, 5)]!;
    final hull = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: cs,
      ).createShader(const Rect.fromLTWH(0, 0, 100, 140));
    final outline = Paint()
      ..color = const Color(0xFFFFE9A8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    if (flame) {
      final fp = Path()
        ..moveTo(50, 140)
        ..cubicTo(42, 122, 38, 112, 50, 96)
        ..cubicTo(62, 112, 58, 122, 50, 140)
        ..close();
      canvas.drawPath(
        fp,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE9A8), Color(0xFFFF8C2A)],
          ).createShader(const Rect.fromLTWH(30, 90, 40, 55)),
      );
    }

    final leftFin = Path()
      ..moveTo(26, 72)
      ..cubicTo(14, 82, 8, 98, 6, 112)
      ..lineTo(27, 103)
      ..close();
    final rightFin = Path()
      ..moveTo(74, 72)
      ..cubicTo(86, 82, 92, 98, 94, 112)
      ..lineTo(73, 103)
      ..close();
    canvas.drawPath(leftFin, hull);
    canvas.drawPath(leftFin, outline);
    canvas.drawPath(rightFin, hull);
    canvas.drawPath(rightFin, outline);

    final body = Path()
      ..moveTo(50, 6)
      ..cubicTo(70, 26, 78, 52, 78, 78)
      ..cubicTo(78, 94, 68, 106, 50, 106)
      ..cubicTo(32, 106, 22, 94, 22, 78)
      ..cubicTo(22, 52, 30, 26, 50, 6)
      ..close();
    canvas.drawPath(body, hull);
    canvas.drawPath(body, outline);

    canvas.save();
    canvas.translate(40, 58);
    canvas.rotate(8 * math.pi / 180);
    canvas.drawOval(
      const Rect.fromLTWH(-6, -24, 12, 48),
      Paint()..color = Colors.white.withOpacity(.28),
    );
    canvas.restore();

    canvas.drawCircle(
      const Offset(50, 58),
      16,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.35, -.3),
          colors: [Color(0xFF9FD8FF), Color(0xFF1D4E8E)],
        ).createShader(const Rect.fromLTWH(34, 42, 32, 32)),
    );
    canvas.drawCircle(
      const Offset(50, 58),
      16,
      Paint()
        ..color = const Color(0xFFFFE9A8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawCircle(const Offset(45, 52), 5, Paint()..color = Colors.white.withOpacity(.8));

    final nozzle = RRect.fromRectAndRadius(const Rect.fromLTWH(29, 94, 42, 11), const Radius.circular(5));
    canvas.drawRRect(nozzle, Paint()..color = const Color(0xFF7A5416));
    canvas.drawRRect(nozzle, outline);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant RocketPainter old) => old.level != level || old.flame != flame;
}

/// The room rocket screen: levels, progress, rewards, reset countdown.
class RocketScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  const RocketScreen({super.key, required this.roomId, this.roomName = ''});

  @override
  State<RocketScreen> createState() => _RocketScreenState();
}

class _RocketScreenState extends State<RocketScreen> {
  int total = 0;
  int target = 500000;
  int level = 1;
  bool launched = false;
  DateTime? resetAt;
  Timer? _tick;
  Timer? _poll;

  static const rewards = [
    [50000, 'الأول'],
    [5000, 'التاني'],
    [5000, 'التالت'],
    [1000, '4 - 10'],
    [1000, '4 - 10'],
    [1000, '4 - 10'],
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _load());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (demo) {
      if (!mounted) return;
      setState(() {
        total = 121761;
        target = 500000;
        level = 2;
        resetAt = DateTime.now().add(const Duration(hours: 4, minutes: 17, seconds: 57));
      });
      return;
    }
    try {
      final r = Map.from(await Supabase.instance.client.rpc('room_rocket_state', params: {'p_room': widget.roomId}) as Map);
      if (!mounted) return;
      setState(() {
        total = (r['total'] as num?)?.toInt() ?? 0;
        target = (r['target'] as num?)?.toInt() ?? 500000;
        level = (r['level'] as num?)?.toInt() ?? 1;
        launched = r['launched'] == true;
        resetAt = DateTime.tryParse('${r['reset_at']}')?.toLocal();
      });
    } catch (_) {}
  }

  String get _countdown {
    final now = DateTime.now();
    final r = resetAt;
    var diff = r == null ? Duration.zero : r.difference(now);
    if (diff.isNegative) diff = Duration.zero;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(diff.inHours)} : ${two(diff.inMinutes % 60)} : ${two(diff.inSeconds % 60)}';
  }

  String _fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

  @override
  Widget build(BuildContext context) {
    final pct = target <= 0 ? 0.0 : (total / target).clamp(0.0, 1.0);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF241608), Color(0xFF160E06), Color(0xFF0E0905)],
            ),
          ),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _RaysPainter())),
            SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(children: [
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_forward, color: gold)),
                    const Spacer(),
                    const Text('صاروخ الغرفة', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    _circle('؟', () => _help()),
                    const SizedBox(width: 6),
                    _circleIcon(Icons.format_list_bulleted, () => _topList()),
                  ]),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    child: Column(children: [
                      const SizedBox(height: 6),
                      Stack(alignment: Alignment.center, children: [
                        Container(
                          width: 300, height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [gold.withOpacity(.30), Colors.transparent]),
                          ),
                        ),
                        Column(children: [
                          RocketArt(level: level, size: 170),
                          Transform.translate(
                            offset: const Offset(0, -10),
                            child: Container(
                              width: 240, height: 46,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(40),
                                gradient: const LinearGradient(colors: [Color(0xFFFFE9A8), Color(0xFFC98F22), Color(0xFF5C3A10)]),
                                border: Border.all(color: const Color(0xFFFFE9A8), width: 2),
                                boxShadow: [BoxShadow(color: gold.withOpacity(.45), blurRadius: 24)],
                              ),
                              child: Center(
                                child: Container(
                                  width: 180, height: 24,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: const Color(0xFF2A1B08),
                                    border: Border.all(color: gold.withOpacity(.8)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ]),
                      ]),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 1; i <= 5; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: GestureDetector(
                                onTap: () => _levelInfo(i),
                                child: Container(
                                  width: 56, height: 56,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF140E08).withOpacity(.85),
                                    border: Border.all(color: i == level ? const Color(0xFFFFD36B) : gold.withOpacity(.35), width: i == level ? 2.5 : 1.5),
                                    boxShadow: i == level ? [BoxShadow(color: gold.withOpacity(.75), blurRadius: 16)] : null,
                                  ),
                                  child: Center(child: Transform.translate(offset: const Offset(0, -4), child: RocketArt(level: i, size: 30, flame: false))),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        height: 14,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: const Color(0xFF2A1B08),
                          border: Border.all(color: gold.withOpacity(.5)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LayoutBuilder(
                            builder: (_, box) => Stack(children: [
                              Positioned(
                                right: 0,
                                top: 0,
                                bottom: 0,
                                width: (box.maxWidth * pct).clamp(0.0, box.maxWidth),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(colors: [Color(0xFFFFE9A8), Color(0xFFE8B84A)]),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text('${_fmt(total)} / ${_fmt(target)}  (${(pct * 100).toStringAsFixed(0)}%)',
                            style: const TextStyle(color: Color(0xFFEAD9B4), fontSize: 13)),
                      ),
                      const SizedBox(height: 6),
                      const Text('أرسل الهدايا لأفضل عشر جوائز', style: TextStyle(color: Color(0xFFFFD36B), fontSize: 14)),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: const Color(0xFF140E08).withOpacity(.85),
                          border: Border.all(color: gold.withOpacity(.75), width: 2),
                        ),
                        child: Row(children: [
                          Container(
                            width: 108, height: 128,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: const Color(0xFF241708),
                              border: Border.all(color: gold, width: 1.6),
                            ),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              const Icon(Icons.monetization_on, color: Color(0xFFFFD36B), size: 44),
                              const SizedBox(height: 6),
                              Text(_fmt(rewards[0][0] as int), style: const TextStyle(color: Color(0xFFFFD36B), fontSize: 17, fontWeight: FontWeight.bold)),
                              const Text('كوينز للأول', style: TextStyle(color: Color(0xFFB99A6A), fontSize: 11)),
                            ]),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GridView.count(
                              crossAxisCount: 3,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                              childAspectRatio: 1.1,
                              children: [
                                for (final r in rewards.skip(1))
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      color: const Color(0xFF241708),
                                      border: Border.all(color: gold.withOpacity(.45)),
                                    ),
                                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                      const Icon(Icons.monetization_on, color: Color(0xFFFFD36B), size: 22),
                                      const SizedBox(height: 3),
                                      Text(_fmt(r[0] as int), style: const TextStyle(color: Color(0xFFEAD9B4), fontSize: 11)),
                                      Text('${r[1]}', style: const TextStyle(color: Color(0xFFB99A6A), fontSize: 9)),
                                    ]),
                                  ),
                              ],
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('العد التنازلي لإعادة التعيين: ', style: TextStyle(color: Color(0xFFEAD9B4), fontSize: 14)),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(_countdown, style: const TextStyle(color: Color(0xFFE85454), fontSize: 15, fontWeight: FontWeight.bold)),
                        ),
                      ]),
                      if (launched) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: gold.withOpacity(.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: gold)),
                          child: const Text('الصاروخ انطلق النهاردة 🚀', style: TextStyle(color: gold, fontSize: 13)),
                        ),
                      ],
                    ]),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _circle(String t, VoidCallback onTap) => InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34, height: 34,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 1.8), color: const Color(0xFF140E08).withOpacity(.7)),
          child: Center(child: Text(t, style: const TextStyle(color: Color(0xFFFFD36B), fontSize: 16))),
        ),
      );

  Widget _circleIcon(IconData i, VoidCallback onTap) => InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34, height: 34,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 1.8), color: const Color(0xFF140E08).withOpacity(.7)),
          child: Icon(i, color: const Color(0xFFFFD36B), size: 18),
        ),
      );

  void _help() {
    showDialog(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF1B1109),
          title: const Text('صاروخ الغرفة', style: TextStyle(color: gold)),
          content: const Text(
            'كل هدية بتتبعت في الغرفة بتزود عدّاد الصاروخ.\nلما الغرفة توصل الهدف، الصاروخ بيطير ويوزّع كوينزات على أكتر 10 داعمين لليوم.\nالعدّاد بيتصفّر كل يوم الساعة 12 بالليل.',
            style: TextStyle(color: Colors.white70, height: 1.6),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
        ),
      ),
    );
  }

  void _topList() {
    showDialog(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF1B1109),
          title: const Text('داعمو اليوم', style: TextStyle(color: gold)),
          content: const Text('أكتر 10 داعمين لليوم هياخدوا الجوائز لما الصاروخ يوصل الهدف.\nشوف ترتيب الداعمين من قائمة الغرفة.', style: TextStyle(color: Colors.white70, height: 1.6)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
        ),
      ),
    );
  }

  void _levelInfo(int i) {
    const names = ['برونزي', 'ذهبي', 'أحمر', 'بنفسجي', 'أزرق'];
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('المستوى $i — صاروخ ${names[i - 1]}'),
      duration: const Duration(seconds: 2),
    ));
  }
}

class _RaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * .30);
    final p = Paint()..color = const Color(0xFFFFD36B).withOpacity(.05);
    for (var i = 0; i < 24; i++) {
      final a0 = i * math.pi / 12;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + size.width * math.cos(a0), c.dy + size.width * math.sin(a0))
        ..lineTo(c.dx + size.width * math.cos(a0 + .10), c.dy + size.width * math.sin(a0 + .10))
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Full-height rocket launch animation shown over the room when the target is
/// reached: the rocket travels from the bottom of the room to the top while
/// gifts and coins rain down.
class RocketFlight extends StatefulWidget {
  final VoidCallback? onDone;
  final int level;
  const RocketFlight({super.key, this.onDone, this.level = 2});

  @override
  State<RocketFlight> createState() => _RocketFlightState();
}

class _RocketFlightState extends State<RocketFlight> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final _rnd = math.Random(7);
  late final List<_Rain> _rain;

  @override
  void initState() {
    super.initState();
    _rain = List.generate(26, (i) => _Rain(
      x: _rnd.nextDouble(),
      delay: _rnd.nextDouble() * .5,
      speed: .5 + _rnd.nextDouble() * .6,
      gift: i % 3 == 0,
      rot: _rnd.nextDouble() * .6 - .3,
    ));
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) widget.onDone?.call();
      })
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          // rocket travels the full room height, bottom -> top
          final rt = (t / .75).clamp(0.0, 1.0);
          final y = h + 140 - (h + 260) * Curves.easeInOut.transform(rt);
          final sway = math.sin(rt * math.pi * 3) * 10;
          return Stack(children: [
            Positioned.fill(
              child: Container(color: const Color(0xFF160E06).withOpacity(.25 * (1 - (t - .8).clamp(0.0, .2) * 5))),
            ),
            Positioned(
              left: 0, right: 0, top: 120,
              child: Opacity(
                opacity: (1 - (t - .6).clamp(0.0, .4) * 2.5).clamp(0.0, 1.0),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xEE181410),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: gold.withOpacity(.6)),
                      boxShadow: [BoxShadow(color: gold.withOpacity(.25), blurRadius: 24)],
                    ),
                    child: const Text('الصاروخ انطلق 🚀 — بوزّع الكوينزات على الغرفة',
                        style: TextStyle(color: Color(0xFFFFD36B), fontSize: 13)),
                  ),
                ),
              ),
            ),
            for (final r in _rain)
              if (t > r.delay)
                Positioned(
                  left: r.x * MediaQuery.of(context).size.width,
                  top: ((t - r.delay) * r.speed * h * 1.1) % (h + 60) - 30,
                  child: Transform.rotate(
                    angle: r.rot,
                    child: r.gift
                        ? const Icon(Icons.card_giftcard, color: Color(0xFFFFD36B), size: 22)
                        : const Icon(Icons.monetization_on, color: Color(0xFFFFE9A8), size: 18),
                  ),
                ),
            Positioned(
              left: MediaQuery.of(context).size.width / 2 - 60 + sway,
              top: y,
              child: Column(children: [
                RocketArt(level: widget.level, size: 120),
                Container(
                  width: 40, height: 90,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [const Color(0xFFFF8C2A).withOpacity(.7), Colors.transparent],
                    ),
                  ),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

class _Rain {
  final double x, delay, speed, rot;
  final bool gift;
  _Rain({required this.x, required this.delay, required this.speed, required this.gift, required this.rot});
}

/// Small rocket + progress used in the room side strip.
class RocketMini extends StatelessWidget {
  final int level;
  final double pct;
  final VoidCallback onTap;
  const RocketMini({super.key, required this.level, required this.pct, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(children: [
        RocketArt(level: level, size: 36),
        const SizedBox(height: 4),
        Container(
          width: 54, height: 7,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: const Color(0xFF2A1B08),
            border: Border.all(color: gold.withOpacity(.5), width: .8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: Colors.transparent,
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD36B)),
            ),
          ),
        ),
      ]),
    );
  }
}
