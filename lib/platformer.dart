import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'games.dart' show gameReward;
import 'main.dart' show gold, demo;

/// Original side-scrolling platformer: walk, jump, stomp enemies, hit question blocks,
/// grab a power star, reach the flag. Own art, drawn in code.
const _rows = 9;

class _Level {
  late List<List<String>> g; // g[row][col]
  late int w;
  final enemies = <_En>[];
  double flagX = 0;
  _Level(int index) {
    final r = math.Random(100 + index * 17);
    w = 70 + index * 18;
    g = List.generate(_rows, (_) => List.filled(w, ' '));
    final gapChance = 0.05 + index * 0.025;
    int c = 0;
    while (c < w) {
      final gap = c > 8 && c < w - 10 && r.nextDouble() < gapChance;
      final len = gap ? 2 + (index > 2 ? 1 : 0) : 3 + r.nextInt(5);
      for (int i = 0; i < len && c + i < w; i++) {
        if (!gap) {
          g[7][c + i] = '#';
          g[8][c + i] = '#';
        }
      }
      c += len;
    }
    for (int x = 0; x < 6; x++) { g[7][x] = '#'; g[8][x] = '#'; }
    for (int x = w - 8; x < w; x++) { g[7][x] = '#'; g[8][x] = '#'; }
    // floating blocks and coins
    for (int x = 10; x < w - 10; x += 5 + r.nextInt(4)) {
      final k = r.nextInt(5);
      if (k == 0) {
        g[4][x] = '?';
        if (r.nextInt(3) == 0) g[4][x] = 'S';
      } else if (k == 1) {
        for (int i = 0; i < 3; i++) g[4][x + i] = i == 1 ? '?' : 'B';
      } else if (k == 2) {
        for (int i = 0; i < 3; i++) g[5][x + i] = 'c';
      } else if (k == 3 && g[7][x] == '#') {
        g[6][x] = 'B';
        g[5][x] = 'B';
      }
    }
    // enemies
    final n = 4 + index * 3;
    for (int i = 0; i < n; i++) {
      final x = 12 + r.nextInt(w - 24);
      if (g[7][x] == '#' && g[6][x] == ' ' && g[7][x + 1] == '#') enemies.add(_En(x.toDouble(), 6.0));
    }
    flagX = (w - 3).toDouble();
  }
  bool solid(int x, int y) {
    if (x < 0 || x >= w) return x < 0 ? true : false;
    if (y < 0) return false;
    if (y >= _rows) return false;
    final t = g[y][x];
    return t == '#' || t == 'B' || t == '?' || t == 'S' || t == 'U';
  }
}

class _En {
  double x, y, dir = -1;
  bool alive = true;
  double vy = 0;
  _En(this.x, this.y);
}

class PlatformerGame extends StatefulWidget {
  const PlatformerGame({super.key});
  @override
  State<PlatformerGame> createState() => _PlatformerGameState();
}

class _PlatformerGameState extends State<PlatformerGame> with SingleTickerProviderStateMixin {
  late final Ticker _tick;
  Duration _last = Duration.zero;
  int lv = 0, lives = 3, coins = 0;
  late _Level L;
  late List<_En> ens;
  double px = 2, py = 6, vx = 0, vy = 0;
  bool onGround = false, left = false, right = false, wantJump = false;
  double star = 0, hurt = 0, camX = 0;
  bool started = false, over = false, won = false, rewarded = false;
  static const pw = .7, ph = .9;

  @override
  void initState() {
    super.initState();
    _load(0);
    if (demo) { started = true; px = 13; py = 5; hurt = 0; }
    _tick = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  void _load(int i) {
    lv = i;
    L = _Level(i);
    ens = [for (final e in L.enemies) _En(e.x, e.y)];
    _respawn();
  }

  void _respawn() {
    px = 2; py = 6; vx = 0; vy = 0; hurt = 1.5; camX = 0;
  }

  void _start() {
    setState(() {
      lives = 3; coins = 0; over = false; won = false; started = true; rewarded = false; star = 0;
      _load(0);
    });
  }

  void _onTick(Duration d) {
    final dt = math.min(0.033, (d - _last).inMicroseconds / 1e6);
    _last = d;
    if (!started || over || won) return;
    _step(dt);
    setState(() {});
  }

  void _loseLife() {
    lives--;
    star = 0;
    if (lives <= 0) {
      over = true;
    } else {
      _respawn();
    }
  }

  void _step(double dt) {
    final target = (right ? 1 : 0) - (left ? 1 : 0);
    vx += (target * 6.5 - vx) * math.min(1, dt * 12);
    if (wantJump && onGround) {
      vy = -13.5;
      onGround = false;
    }
    wantJump = false;
    vy = math.min(vy + 36 * dt, 20);
    // x
    px += vx * dt;
    if (px < 0) px = 0;
    if (_hits(px, py)) {
      px = vx > 0 ? (px + pw).floorToDouble() - pw - .001 : (px).floorToDouble() + 1.001;
      vx = 0;
    }
    // y
    py += vy * dt;
    onGround = false;
    if (_hits(px, py)) {
      if (vy > 0) {
        py = (py + ph).floorToDouble() - ph - .001;
        onGround = true;
      } else {
        final ty = py.floor();
        py = ty + 1.001;
        for (final cx in [px.floor(), (px + pw).floor()]) {
          if (ty >= 0 && ty < _rows && cx >= 0 && cx < L.w) _bump(cx, ty);
        }
      }
      vy = 0;
    }
    if (py > _rows + 1) _loseLife();
    // coins
    for (int y = py.floor(); y <= (py + ph).floor(); y++) {
      for (int x = px.floor(); x <= (px + pw).floor(); x++) {
        if (y >= 0 && y < _rows && x >= 0 && x < L.w && L.g[y][x] == 'c') {
          L.g[y][x] = ' ';
          coins++;
        }
      }
    }
    if (star > 0) star -= dt;
    if (hurt > 0) hurt -= dt;
    // enemies
    for (final e in ens) {
      if (!e.alive) continue;
      e.x += e.dir * 1.6 * dt;
      final ahead = e.dir > 0 ? (e.x + .9).floor() : e.x.floor();
      if (L.solid(ahead, e.y.floor()) || !L.solid(ahead, e.y.floor() + 1)) e.dir = -e.dir;
      if (px + pw > e.x + .1 && px < e.x + .9 && py + ph > e.y + .1 && py < e.y + 1) {
        if (star > 0) {
          e.alive = false;
          coins += 2;
        } else if (vy > 2 && py + ph < e.y + .75) {
          e.alive = false;
          vy = -9;
          coins += 2;
        } else if (hurt <= 0) {
          _loseLife();
          break;
        }
      }
    }
    // flag
    if (px >= L.flagX) {
      if (lv >= 4) {
        won = true;
        if (!rewarded) {
          rewarded = true;
          gameReward(context, 'runner', true);
        }
      } else {
        _load(lv + 1);
      }
    }
    final w = MediaQuery.of(context).size.width;
    final vis = w / _scale(MediaQuery.of(context).size.height);
    camX = (px - vis * .35).clamp(0, math.max(0, L.w - vis)).toDouble();
  }

  double _scale(double h) => math.min((h - 110) / _rows, MediaQuery.of(context).size.width / 11);

  bool _hits(double x, double y) {
    for (int cy = y.floor(); cy <= (y + ph).floor(); cy++) {
      for (int cx = x.floor(); cx <= (x + pw).floor(); cx++) {
        if (L.solid(cx, cy)) return true;
      }
    }
    return false;
  }

  void _bump(int x, int y) {
    final t = L.g[y][x];
    if (t == '?') {
      L.g[y][x] = 'U';
      coins += 5;
    } else if (t == 'S') {
      L.g[y][x] = 'U';
      star = 8;
    }
  }

  Widget _btn(IconData i, void Function(bool) f) => Listener(
        onPointerDown: (_) => f(true),
        onPointerUp: (_) => f(false),
        onPointerCancel: (_) => f(false),
        child: Container(
          width: 74, height: 74,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black54, border: Border.all(color: gold, width: 2)),
          child: Icon(i, color: gold, size: 38),
        ),
      );

  Widget _overlay(String t, String s, String b) => Container(
        color: Colors.black87,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t, style: const TextStyle(color: gold, fontSize: 30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(s, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.6)),
            const SizedBox(height: 16),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: _start, child: Text(b)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('مغامرة النجم')),
        body: LayoutBuilder(builder: (c, box) {
          final sc = math.min((box.maxHeight - 110) / _rows, box.maxWidth / 11);
          return Stack(children: [
            Positioned(left: 0, right: 0, top: 0, height: box.maxHeight - 110, child: CustomPaint(painter: _PlatPainter(this, sc))),
            Positioned(
              top: 6, left: 0, right: 0,
              child: Center(child: Text('المرحلة ${lv + 1}/5   ❤ $lives   🪙 $coins${star > 0 ? '   ⭐ ${star.ceil()}' : ''}', style: const TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 4)]))),
            ),
            Positioned(bottom: 18, left: 16, child: Row(children: [_btn(Icons.arrow_back, (v) => left = v), const SizedBox(width: 12), _btn(Icons.arrow_forward, (v) => right = v)])),
            Positioned(bottom: 18, right: 16, child: _btn(Icons.keyboard_double_arrow_up, (v) { if (v) wantJump = true; })),
            if (!started) Positioned.fill(child: _overlay('مغامرة النجم', 'امشي بالأسهم وانط بالزر.\nانط فوق الأعداء، اضرب علامات الاستفهام من تحت،\nوخد النجمة عشان تبقى لا تُقهر. وصّل للعلم!\n5 مراحل و3 أرواح.', 'ابدأ')),
            if (over) Positioned.fill(child: _overlay('خلصت الأرواح', 'وصلت المرحلة ${lv + 1}\nكوينز: $coins', 'العب تاني')),
            if (won) Positioned.fill(child: _overlay('كسبت! 🎉', 'خلصت كل المراحل\nكوينز: $coins', 'العب تاني')),
          ]);
        }),
      ),
    );
  }
}

class _PlatPainter extends CustomPainter {
  final _PlatformerGameState s;
  final double sc;
  _PlatPainter(this.s, this.sc);
  @override
  void paint(Canvas c, Size size) {
    c.drawRect(Offset.zero & size, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A2A5A), Color(0xFFB8743A)]).createShader(Offset.zero & size));
    c.translate(0, size.height - sc * _rows);
    final L = s.L;
    final cam = s.camX;
    final p = Paint();
    final x0 = cam.floor(), x1 = math.min(L.w, (cam + size.width / sc).ceil() + 1);
    for (int y = 0; y < _rows; y++) {
      for (int x = x0; x < x1; x++) {
        final t = L.g[y][x];
        if (t == ' ') continue;
        final r = Rect.fromLTWH((x - cam) * sc, y * sc, sc + .5, sc + .5);
        if (t == '#') {
          p.color = y == 7 ? const Color(0xFFC8923A) : const Color(0xFF6B4420);
          c.drawRect(r, p);
          c.drawRect(r.deflate(1), Paint()..style = PaintingStyle.stroke..color = Colors.black26);
        } else if (t == 'B') {
          p.color = const Color(0xFF9C5A2A);
          c.drawRect(r.deflate(1), p);
          c.drawRect(r.deflate(1), Paint()..style = PaintingStyle.stroke..color = Colors.black45);
        } else if (t == '?' || t == 'S') {
          p.color = const Color(0xFFFFD36B);
          c.drawRRect(RRect.fromRectAndRadius(r.deflate(1), const Radius.circular(4)), p);
          _text(c, t == 'S' ? '★' : '?', r.center, sc * .6, Colors.brown.shade800);
        } else if (t == 'U') {
          p.color = const Color(0xFF5A4A3A);
          c.drawRect(r.deflate(1), p);
        } else if (t == 'c') {
          c.drawCircle(r.center, sc * .22, Paint()..color = gold);
          c.drawCircle(r.center, sc * .22, Paint()..style = PaintingStyle.stroke..color = Colors.brown);
        }
      }
    }
    // flag
    final fx = (L.flagX - cam) * sc;
    c.drawRect(Rect.fromLTWH(fx, 3 * sc, 4, 4 * sc), Paint()..color = Colors.white);
    final path = Path()..moveTo(fx + 4, 3 * sc)..lineTo(fx + 4 + sc, 3.5 * sc)..lineTo(fx + 4, 4 * sc)..close();
    c.drawPath(path, Paint()..color = gold);
    // enemies
    for (final e in s.ens) {
      if (!e.alive) continue;
      final r = Rect.fromLTWH((e.x - cam) * sc, e.y * sc + sc * .15, sc * .9, sc * .85);
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(sc * .3)), Paint()..color = const Color(0xFF8A1F2B));
      c.drawCircle(r.center.translate(-sc * .17, -sc * .1), sc * .1, Paint()..color = Colors.white);
      c.drawCircle(r.center.translate(sc * .17, -sc * .1), sc * .1, Paint()..color = Colors.white);
      c.drawCircle(r.center.translate(-sc * .17 + e.dir * 2, -sc * .08), sc * .05, Paint()..color = Colors.black);
      c.drawCircle(r.center.translate(sc * .17 + e.dir * 2, -sc * .08), sc * .05, Paint()..color = Colors.black);
    }
    // player
    if (s.hurt <= 0 || (s.hurt * 10).floor() % 2 == 0) {
      final r = Rect.fromLTWH((s.px - cam) * sc, s.py * sc, _PlatformerGameState.pw * sc, _PlatformerGameState.ph * sc);
      final col = s.star > 0 && (s.star * 8).floor() % 2 == 0 ? Colors.white : const Color(0xFFFFC93C);
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(sc * .3)), Paint()..color = col);
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(sc * .3)), Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0xFF7A4A08));
      final dir = s.vx < -.5 ? -1.0 : 1.0;
      c.drawCircle(r.center.translate(dir * sc * .1 - sc * .08, -sc * .1), sc * .07, Paint()..color = Colors.black);
      c.drawCircle(r.center.translate(dir * sc * .1 + sc * .12, -sc * .1), sc * .07, Paint()..color = Colors.black);
      _text(c, '★', r.topCenter.translate(0, sc * .1), sc * .3, const Color(0xFF7A4A08));
    }
  }

  void _text(Canvas c, String t, Offset o, double sz, Color col) {
    final tp = TextPainter(text: TextSpan(text: t, style: TextStyle(fontSize: sz, color: col, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
