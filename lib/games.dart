import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ludo.dart';
import 'platformer.dart';
import 'webgame.dart';
import 'main.dart' show gold, card, bg, demo;

/// Skill-only games. No coins, no betting, no random payouts.
class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});

  Widget _tile(BuildContext c, String title, String sub, IconData icon, Widget Function() page) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => page())),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: gold.withOpacity(.5)),
          gradient: const LinearGradient(colors: [Color(0xFF3A2410), Color(0xFF24170B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Row(children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withOpacity(.15), border: Border.all(color: gold)),
            child: Icon(icon, color: gold, size: 34),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: gold, fontSize: 19, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ]),
          ),
          const Icon(Icons.play_circle_fill, color: gold, size: 34),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('ألعاب مهارة', style: TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      const Text('مجانية بالكامل، النتيجة بمهارتك بس.', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 16),
      _tile(context, 'لودو أونلاين', '٤ لاعبين على النت · الكراسي الفاضية بيكمّلها روبوت', Icons.castle, () => const LudoScreen()),
      const SizedBox(height: 12),
      _tile(context, 'النجم الجري', 'اجري واقفز وجمّع النجوم، وانط فوق الأعداء', Icons.directions_run, () => const RunnerGame()),
      const SizedBox(height: 12),
      _tile(context, 'أسئلة وأجوبة', '10 أسئلة، 15 ثانية لكل سؤال', Icons.quiz, () => const QuizGame()),
      const SizedBox(height: 12),
      _tile(context, 'مغامرة النجم', '5 مراحل، أعداء، علامات استفهام، نجمة قوة وعلم', Icons.flag, () => const PlatformerGame()),
      const SizedBox(height: 12),
      _tile(context, 'سباق السيارات', 'تفادى السيارات وجمّع النجوم', Icons.sports_score, () => const RaceGame()),
      const SizedBox(height: 18),
      const Text('ألعاب ويب', style: TextStyle(color: gold, fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      const Text('بتفتح من لينكها الرسمي. لعب على نفس الجهاز.', style: TextStyle(color: Colors.white60, fontSize: 13)),
      const SizedBox(height: 12),
      _tile(context, 'لودو', 'من 2 لـ 4 لاعبين على نفس الجهاز أو مع البوت', Icons.casino, () => const WebGamePage(title: 'لودو', url: 'https://bocaletto-luca.github.io/Ludo/')),
      const SizedBox(height: 12),
      _tile(context, 'دومينو', 'لاعب واحد أو أكتر على نفس الجهاز، مع خصوم بوت', Icons.grid_view, () => const WebGamePage(title: 'دومينو', url: 'https://bocaletto-luca.github.io/Domino/')),
    ]);
  }
}

Widget _overlay(String title, String sub, VoidCallback onTap, String btn) => Center(
      child: Container(
        padding: const EdgeInsets.all(22),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: const Color(0xEE24170B), borderRadius: BorderRadius.circular(22), border: Border.all(color: gold)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: const TextStyle(color: gold, fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16)),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12)),
            onPressed: onTap,
            child: Text(btn, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );

// ---------------------------------------------------------------- Runner

class _Obj {
  final int type; // 0 block, 1 enemy, 2 gap, 3 star
  final double x, w, h;
  bool alive = true;
  _Obj(this.type, this.x, this.w, this.h);
}

class RunnerGame extends StatefulWidget {
  const RunnerGame({super.key});
  @override
  State<RunnerGame> createState() => _RunnerGameState();
}

class _RunnerGameState extends State<RunnerGame> with SingleTickerProviderStateMixin {
  late final Ticker _tick;
  Duration _last = Duration.zero;
  final _rnd = math.Random();
  static const px = 90.0;
  static const gravity = 2100.0;
  double dist = 0, y = 0, vy = 0, nextX = 600, speed = 260, anim = 0;
  int jumps = 0, stars = 0, stomps = 0, best = 0;
  bool started = false, over = false;
  List<_Obj> objs = [];

  @override
  void initState() {
    super.initState();
    _tick = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  int get score => (dist / 10).floor() + stars * 20 + stomps * 50;

  void _reset() {
    dist = 0; y = 0; vy = 0; nextX = 600; speed = 260; jumps = 0; stars = 0; stomps = 0;
    objs = [];
    over = false; started = true;
  }

  void _jump() {
    if (!started || over) {
      if (over) return;
      setState(_reset);
      return;
    }
    if (jumps < 2) {
      vy = jumps == 0 ? 780 : 660;
      jumps++;
    }
  }

  bool _inGap(double sx) {
    for (final o in objs) {
      if (o.type == 2 && px + 4 > o.x - dist && px - 4 < o.x - dist + o.w) return true;
    }
    return false;
  }

  void _spawn(double w) {
    while (nextX < dist + w + 400) {
      final r = _rnd.nextInt(10);
      final gapSpace = 340 + speed * 0.45;
      if (r < 3) {
        objs.add(_Obj(0, nextX, 44, 44 + (_rnd.nextBool() ? 0 : 20)));
        if (_rnd.nextBool()) objs.add(_Obj(3, nextX + 2, 24, 120 + _rnd.nextDouble() * 40));
      } else if (r < 6) {
        objs.add(_Obj(1, nextX, 34, 32));
      } else if (r < 8) {
        objs.add(_Obj(2, nextX, 110, 0));
        objs.add(_Obj(3, nextX + 40, 24, 130));
      } else {
        for (var i = 0; i < 4; i++) {
          objs.add(_Obj(3, nextX + i * 46, 24, 60 + math.sin(i * .9) * 50));
        }
      }
      nextX += gapSpace + _rnd.nextDouble() * 160;
    }
    objs.removeWhere((o) => o.x - dist < -200);
  }

  void _onTick(Duration d) {
    final dt = math.min(0.033, (d - _last).inMicroseconds / 1e6);
    _last = d;
    if (!started || over) return;
    final w = MediaQuery.of(context).size.width;
    speed = math.min(560, 260 + dist / 45);
    dist += speed * dt;
    anim += dt * speed / 40;
    vy -= gravity * dt;
    y += vy * dt;
    final gap = _inGap(px);
    if (y <= 0 && !gap) {
      y = 0; vy = 0; jumps = 0;
    }
    if (y < -90) {
      _end();
      return;
    }
    _spawn(w);
    for (final o in objs) {
      if (!o.alive) continue;
      final sx = o.x - dist;
      final hit = px + 14 > sx && px - 14 < sx + o.w;
      if (o.type == 0 && hit && y < o.h - 12) {
        _end();
        return;
      }
      if (o.type == 1 && hit && y < o.h) {
        if (vy < 0 && y > o.h - 22) {
          o.alive = false;
          stomps++;
          vy = 520;
          jumps = 1;
        } else {
          _end();
          return;
        }
      }
      if (o.type == 3 && hit && (y + 22 - o.h).abs() < 40) {
        o.alive = false;
        stars++;
      }
    }
    setState(() {});
  }

  void _end() {
    over = true;
    if (score > best) best = score;
    gameReward(context, 'runner', score >= 200);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('النجم الجري')),
      body: LayoutBuilder(builder: (c, box) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _jump(),
          child: Stack(children: [
            Positioned.fill(
              child: CustomPaint(painter: _RunnerPainter(this, box.maxHeight)),
            ),
            Positioned(
              top: 10, right: 14,
              child: Text('${score}  ⭐ $stars', style: const TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            if (!started) _overlay('النجم الجري', 'دوس على الشاشة عشان تقفز. دوس مرتين للقفزة المزدوجة.\nانط فوق الأعداء عشان تقتلهم.', () => setState(_reset), 'ابدأ'),
            if (over) _overlay('خسرت', 'النتيجة: $score\nأحسن نتيجة: $best', () => setState(_reset), 'العب تاني'),
          ]),
        );
      }),
    );
  }
}

class _RunnerPainter extends CustomPainter {
  final _RunnerGameState g;
  final double h;
  _RunnerPainter(this.g, this.h);

  @override
  void paint(Canvas canvas, Size size) {
    final groundY = size.height * 0.75;
    // sky
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF150D07), Color(0xFF5A3A12)]).createShader(Offset.zero & size),
    );
    // parallax diamonds
    final dp = Paint()..color = gold.withOpacity(.10);
    for (var i = 0; i < 8; i++) {
      final x = ((i * 170.0) - g.dist * 0.2) % (size.width + 120) - 60;
      final yy = 60.0 + (i % 3) * 70;
      final p = Path()..moveTo(x, yy - 18)..lineTo(x + 14, yy)..lineTo(x, yy + 18)..lineTo(x - 14, yy)..close();
      canvas.drawPath(p, dp);
    }
    // ground with gaps
    final gp = Paint()..color = const Color(0xFF7A5314);
    final gl = Paint()..color = gold;
    var segStart = 0.0;
    final gaps = [for (final o in g.objs) if (o.type == 2) o]..sort((a, b) => a.x.compareTo(b.x));
    void seg(double a, double b) {
      if (b <= a) return;
      canvas.drawRect(Rect.fromLTRB(a, groundY, b, size.height), gp);
      canvas.drawRect(Rect.fromLTRB(a, groundY, b, groundY + 5), gl);
    }
    for (final o in gaps) {
      final sx = o.x - g.dist;
      seg(segStart, math.min(sx, size.width));
      segStart = math.max(segStart, sx + o.w);
    }
    seg(segStart, size.width);

    // objects
    for (final o in g.objs) {
      if (!o.alive) continue;
      final sx = o.x - g.dist;
      if (sx > size.width + 50 || sx < -150) continue;
      if (o.type == 0) {
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(sx, groundY - o.h, o.w, o.h), const Radius.circular(6));
        canvas.drawRRect(r, Paint()..color = const Color(0xFF8A5A1E));
        canvas.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = gold);
        canvas.drawLine(Offset(sx + 4, groundY - o.h / 2), Offset(sx + o.w - 4, groundY - o.h / 2), Paint()..color = gold.withOpacity(.6)..strokeWidth = 2);
      } else if (o.type == 1) {
        final cx = sx + o.w / 2;
        canvas.drawOval(Rect.fromLTWH(sx, groundY - o.h, o.w, o.h), Paint()..color = const Color(0xFFB03A2E));
        canvas.drawCircle(Offset(cx - 7, groundY - o.h / 2 - 3), 5, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(cx + 7, groundY - o.h / 2 - 3), 5, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(cx - 6, groundY - o.h / 2 - 2), 2.2, Paint()..color = Colors.black);
        canvas.drawCircle(Offset(cx + 8, groundY - o.h / 2 - 2), 2.2, Paint()..color = Colors.black);
      } else if (o.type == 3) {
        _star(canvas, Offset(sx + 12, groundY - o.h), 13, Paint()..color = gold);
      }
    }

    // player (original character: gold cap with star, blue overalls)
    final feet = groundY - g.y;
    final step = g.y > 0 ? 0.0 : math.sin(g.anim) * 5;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(_RunnerGameState.px - 12 + step, feet - 12, 10, 12), const Radius.circular(3)), Paint()..color = const Color(0xFF3B2412));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(_RunnerGameState.px + 2 - step, feet - 12, 10, 12), const Radius.circular(3)), Paint()..color = const Color(0xFF3B2412));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(_RunnerGameState.px - 13, feet - 32, 26, 22), const Radius.circular(7)), Paint()..color = const Color(0xFF1F6FB5));
    canvas.drawCircle(Offset(_RunnerGameState.px, feet - 38), 12, Paint()..color = const Color(0xFFF2C9A0));
    canvas.drawArc(Rect.fromCircle(center: Offset(_RunnerGameState.px, feet - 40), radius: 13), math.pi, math.pi, true, Paint()..color = gold);
    canvas.drawRect(Rect.fromLTWH(_RunnerGameState.px, feet - 42, 17, 4), Paint()..color = gold);
    _star(canvas, Offset(_RunnerGameState.px, feet - 46), 4, Paint()..color = const Color(0xFF150D07));
    canvas.drawCircle(Offset(_RunnerGameState.px + 5, feet - 37), 2, Paint()..color = Colors.black);
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * .45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

// ---------------------------------------------------------------- Quiz

class _Q {
  final String q;
  final List<String> a; // first is correct
  const _Q(this.q, this.a);
}

const _bank = <_Q>[
  _Q('ما هي عاصمة مصر؟', ['القاهرة', 'الإسكندرية', 'الجيزة', 'أسوان']),
  _Q('أطول نهر في أفريقيا؟', ['النيل', 'الكونغو', 'النيجر', 'الزامبيزي']),
  _Q('أكبر كوكب في المجموعة الشمسية؟', ['المشتري', 'زحل', 'الأرض', 'نبتون']),
  _Q('ما هي عاصمة السعودية؟', ['الرياض', 'جدة', 'مكة', 'الدمام']),
  _Q('ناتج 12 × 12؟', ['144', '124', '132', '148']),
  _Q('من هو الملك الذي بنى الهرم الأكبر؟', ['خوفو', 'خفرع', 'منكاورع', 'رمسيس']),
  _Q('أكبر محيط في العالم؟', ['الهادي', 'الأطلسي', 'الهندي', 'المتجمد الشمالي']),
  _Q('ما هي عاصمة فرنسا؟', ['باريس', 'ليون', 'مرسيليا', 'نيس']),
  _Q('الكوكب الأحمر هو؟', ['المريخ', 'الزهرة', 'عطارد', 'أورانوس']),
  _Q('ما هي عاصمة اليابان؟', ['طوكيو', 'أوساكا', 'كيوتو', 'سابورو']),
  _Q('أسرع حيوان بري؟', ['الفهد', 'الأسد', 'الحصان', 'الغزال']),
  _Q('كم عدد لاعبي فريق كرة القدم داخل الملعب؟', ['11', '9', '10', '12']),
  _Q('المنصورة تتبع أي محافظة؟', ['الدقهلية', 'الغربية', 'الشرقية', 'دمياط']),
  _Q('ما هي عاصمة المغرب؟', ['الرباط', 'الدار البيضاء', 'مراكش', 'فاس']),
  _Q('الغاز الذي نتنفسه ونحتاجه للحياة؟', ['الأكسجين', 'النيتروجين', 'الهيليوم', 'الهيدروجين']),
  _Q('الجذر التربيعي للعدد 81؟', ['9', '8', '7', '11']),
  _Q('أكبر دولة عربية من حيث المساحة؟', ['الجزائر', 'السعودية', 'مصر', 'السودان']),
  _Q('من هو الأديب المصري الحاصل على جائزة نوبل للأدب؟', ['نجيب محفوظ', 'طه حسين', 'توفيق الحكيم', 'يوسف إدريس']),
  _Q('أين أقيمت كأس العالم 2022؟', ['قطر', 'روسيا', 'البرازيل', 'ألمانيا']),
  _Q('ما هي عاصمة تركيا؟', ['أنقرة', 'إسطنبول', 'إزمير', 'بورصة']),
  _Q('أصغر عدد أولي؟', ['2', '1', '3', '0']),
  _Q('ما هي عاصمة ألمانيا؟', ['برلين', 'ميونخ', 'هامبورغ', 'فرانكفورت']),
  _Q('الرمز الكيميائي للذهب؟', ['Au', 'Ag', 'Fe', 'Go']),
  _Q('سور الصين العظيم يقع في أي دولة؟', ['الصين', 'اليابان', 'الهند', 'كوريا']),
  _Q('كم عدد أضلاع الشكل السداسي؟', ['6', '5', '7', '8']),
  _Q('ما هي عاصمة الإمارات؟', ['أبوظبي', 'دبي', 'الشارقة', 'العين']),
  _Q('القناة التي تربط البحر المتوسط بالبحر الأحمر؟', ['قناة السويس', 'قناة بنما', 'قناة كيل', 'قناة السويس الجديدة فقط']),
  _Q('ناتج 15 + 27؟', ['42', '41', '43', '52']),
  _Q('أكبر صحراء حارة في العالم؟', ['الصحراء الكبرى', 'الربع الخالي', 'صحراء النقب', 'صحراء جوبي']),
  _Q('كم عدد قارات العالم (حسب التقسيم الشائع)؟', ['7', '5', '6', '8']),
];

class QuizGame extends StatefulWidget {
  const QuizGame({super.key});
  @override
  State<QuizGame> createState() => _QuizGameState();
}

class _QuizGameState extends State<QuizGame> {
  final _rnd = math.Random();
  List<_Q> qs = [];
  List<String> opts = [];
  int idx = 0, score = 0, correct = 0, left = 15, picked = -1;
  bool started = false, done = false;
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _start() {
    qs = ([..._bank]..shuffle(_rnd)).take(10).toList();
    idx = 0; score = 0; correct = 0; done = false; started = true;
    _show();
  }

  void _show() {
    final q = qs[idx];
    opts = [...q.a]..shuffle(_rnd);
    left = 15; picked = -1;
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => left--);
      if (left <= 0) {
        t.cancel();
        _next();
      }
    });
    setState(() {});
  }

  void _pick(int i) {
    if (picked != -1) return;
    _t?.cancel();
    final ok = opts[i] == qs[idx].a.first;
    setState(() {
      picked = i;
      if (ok) {
        correct++;
        score += 10 + left;
      }
    });
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) _next();
    });
  }

  void _next() {
    if (!mounted) return;
    if (idx >= qs.length - 1) {
      _t?.cancel();
      setState(() => done = true);
      gameReward(context, 'quiz', correct * 2 >= qs.length);
      return;
    }
    idx++;
    _show();
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (!started) {
      body = _overlay('أسئلة وأجوبة', '10 أسئلة، 15 ثانية لكل سؤال.\nكل ما تجاوب أسرع تاخد نقط أكتر.', _start, 'ابدأ');
    } else if (done) {
      body = _overlay('خلصت', 'إجاباتك الصح: $correct من ${qs.length}\nالنقاط: $score', _start, 'العب تاني');
    } else {
      final q = qs[idx];
      body = Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('سؤال ${idx + 1}/${qs.length}', style: const TextStyle(color: Colors.white70)),
            Text('النقاط: $score', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
            Text('⏱ $left', style: TextStyle(color: left <= 5 ? Colors.redAccent : gold, fontWeight: FontWeight.bold, fontSize: 18)),
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: left / 15, color: gold, backgroundColor: card, minHeight: 6),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withOpacity(.5))),
            child: Text(q.q, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 22),
          for (var i = 0; i < opts.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _pick(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: picked == -1
                        ? card
                        : opts[i] == q.a.first
                            ? const Color(0xFF1E6B3A)
                            : (picked == i ? const Color(0xFF8A2222) : card),
                    border: Border.all(color: gold.withOpacity(.45)),
                  ),
                  child: Text(opts[i], textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18)),
                ),
              ),
            ),
        ]),
      );
    }
    return Scaffold(appBar: AppBar(title: const Text('أسئلة وأجوبة')), body: body);
  }
}

// ---------------------------------------------------------------- Race

class _Car {
  int lane;
  double y;
  final int kind; // 0 enemy, 1 star
  final Color color;
  _Car(this.lane, this.y, this.kind, this.color);
}

class RaceGame extends StatefulWidget {
  const RaceGame({super.key});
  @override
  State<RaceGame> createState() => _RaceGameState();
}

class _RaceGameState extends State<RaceGame> with SingleTickerProviderStateMixin {
  late final Ticker _tick;
  Duration _last = Duration.zero;
  final _rnd = math.Random();
  int lane = 1, stars = 0, best = 0;
  double laneX = 1, dist = 0, speed = 300, spawnT = 0;
  bool started = false, over = false;
  List<_Car> cars = [];
  static const colors = [Color(0xFFB03A2E), Color(0xFF2E86C1), Color(0xFF28B463), Color(0xFF8E44AD), Color(0xFFD68910)];

  @override
  void initState() {
    super.initState();
    _tick = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  int get score => (dist / 20).floor() + stars * 25;

  void _reset() {
    lane = 1; laneX = 1; stars = 0; dist = 0; speed = 300; spawnT = 0; cars = [];
    over = false; started = true;
  }

  void _move(int d) {
    if (!started || over) return;
    lane = (lane + d).clamp(0, 2);
  }

  void _onTick(Duration d) {
    final dt = math.min(0.033, (d - _last).inMicroseconds / 1e6);
    _last = d;
    if (!started || over) return;
    final size = MediaQuery.of(context).size;
    final ch = size.height;
    speed = math.min(720, 300 + dist / 40);
    dist += speed * dt;
    laneX += (lane - laneX) * math.min(1, dt * 14);
    spawnT -= dt;
    if (spawnT <= 0) {
      final l = _rnd.nextInt(3);
      final star = _rnd.nextInt(4) == 0;
      cars.add(_Car(l, -80, star ? 1 : 0, colors[_rnd.nextInt(colors.length)]));
      spawnT = math.max(0.45, 1.1 - dist / 12000) + _rnd.nextDouble() * 0.3;
    }
    final py = ch * 0.78;
    for (final c in cars) {
      c.y += (speed * (c.kind == 0 ? 0.65 : 0.8)) * dt;
      if ((c.lane - laneX).abs() < 0.6 && (c.y - py).abs() < 60) {
        if (c.kind == 1) {
          stars++;
          c.y = 5000;
        } else {
          over = true;
          if (score > best) best = score;
          gameReward(context, 'race', score >= 200);
        }
      }
    }
    cars.removeWhere((c) => c.y > ch + 100);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سباق السيارات')),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (t) {
          if (!started) {
            setState(_reset);
            return;
          }
          final w = MediaQuery.of(context).size.width;
          _move(t.globalPosition.dx < w / 2 ? -1 : 1);
        },
        onHorizontalDragEnd: (e) {
          final v = e.primaryVelocity ?? 0;
          if (v.abs() > 100) _move(v > 0 ? 1 : -1);
        },
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _RacePainter(this))),
          Positioned(top: 10, right: 14, child: Text('$score  ⭐ $stars', style: const TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.bold))),
          if (!started) _overlay('سباق السيارات', 'دوس على يمين أو شمال الشاشة عشان تغير المسار.\nتفادى السيارات وجمّع النجوم.', () => setState(_reset), 'ابدأ'),
          if (over) _overlay('اتخبطت', 'النتيجة: $score\nأحسن نتيجة: $best', () => setState(_reset), 'العب تاني'),
        ]),
      ),
    );
  }
}

class _RacePainter extends CustomPainter {
  final _RaceGameState g;
  _RacePainter(this.g);

  void _car(Canvas canvas, double cx, double cy, Color col, {bool player = false}) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: 44, height: 78), const Radius.circular(12));
    canvas.drawRRect(r, Paint()..color = col);
    canvas.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = player ? 3 : 1.5..color = player ? gold : Colors.black45);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy - 8), width: 32, height: 22), const Radius.circular(6)), Paint()..color = Colors.black54);
    canvas.drawRect(Rect.fromCenter(center: Offset(cx - 14, cy - 30), width: 8, height: 5), Paint()..color = Colors.yellow);
    canvas.drawRect(Rect.fromCenter(center: Offset(cx + 14, cy - 30), width: 8, height: 5), Paint()..color = Colors.yellow);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    final roadW = math.min(size.width - 30, 330.0);
    final left = (size.width - roadW) / 2;
    final laneW = roadW / 3;
    canvas.drawRect(Rect.fromLTWH(left, 0, roadW, size.height), Paint()..color = const Color(0xFF2B2B2B));
    final edge = Paint()..color = gold..strokeWidth = 4;
    canvas.drawLine(Offset(left, 0), Offset(left, size.height), edge);
    canvas.drawLine(Offset(left + roadW, 0), Offset(left + roadW, size.height), edge);
    final dash = Paint()..color = Colors.white54..strokeWidth = 3;
    final off = (g.dist * 0.7) % 60;
    for (var i = 1; i < 3; i++) {
      for (var y = -60.0 + off; y < size.height; y += 60) {
        canvas.drawLine(Offset(left + laneW * i, y), Offset(left + laneW * i, y + 30), dash);
      }
    }
    double lx(num l) => left + laneW * (l + 0.5);
    for (final c in g.cars) {
      if (c.kind == 1) {
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final rr = i.isEven ? 16.0 : 7.0;
          final a = -math.pi / 2 + i * math.pi / 5;
          final p = Offset(lx(c.lane) + rr * math.cos(a), c.y + rr * math.sin(a));
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
        canvas.drawPath(path, Paint()..color = gold);
      } else {
        _car(canvas, lx(c.lane), c.y, c.color);
      }
    }
    _car(canvas, lx(g.laneX), size.height * 0.78, const Color(0xFF1F3A5F), player: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}


/// Daily-capped reward for finishing a skill game well. Server enforces the cap (50 coins per game per day).
Future<void> gameReward(BuildContext context, String game, bool won) async {
  if (demo || !won) return;
  try {
    final r = await Supabase.instance.client.rpc('game_reward', params: {'p_game': game, 'p_won': true});
    final n = ((r as Map)['reward'] ?? 0) as num;
    if (n > 0 && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Directionality(textDirection: TextDirection.rtl, child: Text('مبروك! كسبت ${n.toInt()} كوينز 🪙'))));
    }
  } catch (_) {}
}
