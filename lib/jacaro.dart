import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show gold, demo;

const _goldHi = Color(0xFFFFE9A8);
const _ink = Color(0xFF0B0906);
const _house = [Color(0xFF8A2222), Color(0xFF1B3AC9), Color(0xFF1E7B3A), Color(0xFFB8860B)];

/// جاكارو — the Jackaroo board game: four houses, a cross track, dice and cards.
/// You against three bots; no betting, only the capped daily game reward.
class JacaroScreen extends StatefulWidget {
  final String? roomId;
  const JacaroScreen({super.key, this.roomId});
  @override
  State<JacaroScreen> createState() => _JacaroScreenState();
}

class _JacaroScreenState extends State<JacaroScreen> {
  static const int trackLen = 40;
  final math.Random _rnd = math.Random();

  // -1 = still in the house, 0..trackLen-1 = on the track, trackLen = home (star)
  List<List<int>> marbles = [[-1, -1, -1, -1], [-1, -1, -1, -1], [-1, -1, -1, -1], [-1, -1, -1, -1]];
  List<List<int>> cards = [[], [], [], []];
  int turn = 0;
  int die = 0;
  bool rolled = false;
  bool over = false;
  String msg = 'دورك · ارمي الزهر';
  int coins = 0;
  int selectedMarble = -1;

  static const _cardKinds = ['+3', '+5', '−2', 'تقدم', 'تبديل'];

  @override
  void initState() {
    super.initState();
    for (var p = 0; p < 4; p++) {
      for (var i = 0; i < 3; i++) {
        cards[p].add(_rnd.nextInt(_cardKinds.length));
      }
    }
  }

  void _roll() {
    if (turn != 0 || over || rolled) return;
    setState(() {
      die = 1 + _rnd.nextInt(6);
      rolled = true;
      msg = 'رميت $die · اختار كورة';
    });
  }

  bool _canMove(int p) => marbles[p].any((m) => m < trackLen) && marbles[p].any((m) => m != trackLen);

  void _move(int p, int idx) {
    final cur = marbles[p][idx];
    var steps = die;
    var target = cur < 0 ? 0 : cur + steps;
    if (target > trackLen) target = trackLen;
    marbles[p][idx] = target;
    // send an opponent standing on the same cell back home
    for (var o = 0; o < 4; o++) {
      if (o == p) continue;
      for (var i = 0; i < 4; i++) {
        if (marbles[o][i] == target && target < trackLen) marbles[o][i] = -1;
      }
    }
    if (marbles[p].every((m) => m == trackLen)) {
      _win(p);
      setState(() {});
      return;
    }
    _next();
  }

  Future<void> _win(int p) async {
    over = true;
    setState(() => msg = p == 0 ? 'كسبت! 🎉' : 'الخصم كسب — جرّب تاني');
    if (p != 0) return;
    try {
      if (demo) {
        setState(() => coins = 500);
        return;
      }
      final r = await Supabase.instance.client.rpc('game_reward', params: {'p_game': 'jacaro', 'p_won': true});
      final n = ((r as Map)['reward'] ?? 0) as num;
      if (mounted) setState(() => coins = n.toInt());
    } catch (_) {}
  }

  void _useCard(int i) {
    if (turn != 0 || over || !rolled) return;
    final kind = cards[0].removeAt(i);
    setState(() {
      switch (kind) {
        case 0:
          die += 3;
        case 1:
          die += 5;
        case 2:
          die = math.max(1, die - 2);
        case 3:
          die += 1;
        default:
          die = 6;
      }
      msg = 'استخدمت الكارت · الحركة بقت $die';
    });
  }

  void _next() {
    rolled = false;
    die = 0;
    turn = (turn + 1) % 4;
    setState(() => msg = turn == 0 ? 'دورك · ارمي الزهر' : 'دور الخصم…');
    if (turn != 0) {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted || over || turn == 0) return;
        _botTurn();
      });
    }
  }

  void _botTurn() {
    if (over) return;
    setState(() {
      die = 1 + _rnd.nextInt(6);
      rolled = true;
    });
    final movable = <int>[for (var i = 0; i < 4; i++) if (marbles[turn][i] != trackLen) i];
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted || over) return;
      if (movable.isEmpty) {
        _next();
        return;
      }
      _move(turn, movable[_rnd.nextInt(movable.length)]);
    });
  }

  void _tapMarble(int i) {
    if (turn != 0 || over) return;
    if (!rolled) {
      setState(() => msg = 'ارمي الزهر الأول');
      return;
    }
    if (marbles[0][i] == trackLen) return;
    _move(0, i);
  }

  void _newGame() {
    setState(() {
      marbles = List.generate(4, (_) => [-1, -1, -1, -1]);
      cards = List.generate(4, (_) => [for (var i = 0; i < 3; i++) _rnd.nextInt(_cardKinds.length)]);
      turn = 0;
      die = 0;
      rolled = false;
      over = false;
      coins = 0;
      msg = 'دورك · ارمي الزهر';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _ink,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: Column(children: [
              Row(children: [
                IconButton(icon: const Icon(Icons.chevron_right, color: _goldHi), onPressed: () => Navigator.pop(context)),
                const Expanded(
                  child: Text('جاكارو', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w900, color: _goldHi)),
                ),
                GestureDetector(
                  onTap: _newGame,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0xFF241708), borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(.6))),
                    child: const Text('لعبة جديدة', style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: _goldHi, fontWeight: FontWeight.w800)),
                  ),
                ),
              ]),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (var p = 1; p < 4; p++)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 26, height: 26, decoration: BoxDecoration(shape: BoxShape.circle, color: _house[p], border: Border.all(color: _goldHi, width: 1.3))),
                    const SizedBox(width: 5),
                    Text('${marbles[p].where((m) => m == trackLen).length}/4',
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w800)),
                  ]),
              ]),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: GestureDetector(
                      onTapUp: (d) {
                        final box = context.findRenderObject() as RenderBox?;
                        if (box == null) return;
                        final cell = _cellUnder(d.localPosition, box.size);
                        if (cell != null) _tapMarble(cell);
                      },
                      child: CustomPaint(painter: _JacaroPainter(marbles, trackLen, die)),
                    ),
                  ),
                ),
              ),
              Text(msg, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: _goldHi)),
              if (coins > 0) Text('+$coins كوين', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white70)),
              const SizedBox(height: 6),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  children: [
                    for (var i = 0; i < cards[0].length; i++)
                      GestureDetector(
                        onTap: () => _useCard(i),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B1208),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: gold.withOpacity(.7)),
                          ),
                          alignment: Alignment.center,
                          child: Text(_cardKinds[cards[0][i]],
                              style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: _goldHi, fontWeight: FontWeight.w900)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _roll,
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [Color(0xFFFFF3C4), Color(0xFFC98F22)]),
                        border: Border.all(color: gold, width: 1.4),
                      ),
                      alignment: Alignment.center,
                      child: Text(rolled ? 'الحركة: $die' : 'ارمي الزهر',
                          style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w900, color: _ink)),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  /// Which of my marbles sits under a tap (only my own house/track cells).
  int? _cellUnder(Offset p, Size size) {
    final cells = _JacaroPainter.trackPoints(size);
    for (var i = 0; i < 4; i++) {
      final at = marbles[0][i];
      if (at == trackLen) continue;
      final c = at < 0 ? _JacaroPainter.housePoint(size, 0, i) : cells[at];
      if ((c - p).distance < size.width * .045) return i;
    }
    return null;
  }
}

class _JacaroPainter extends CustomPainter {
  final List<List<int>> marbles;
  final int trackLen;
  final int die;
  _JacaroPainter(this.marbles, this.trackLen, this.die);

  /// A cross-shaped loop of 40 cells around the four houses.
  static List<Offset> trackPoints(Size s) {
    final w = s.width;
    final out = <Offset>[];
    const per = 10; // cells per side of the loop
    final step = w / (per + 2);
    // top edge (right to left), right edge (top to bottom), bottom edge, left edge
    for (var i = 0; i < per; i++) {
      out.add(Offset(w * .32 + i * step, step)); // top run
    }
    for (var i = 0; i < per; i++) {
      out.add(Offset(w - step, w * .32 + i * step)); // right run
    }
    for (var i = 0; i < per; i++) {
      out.add(Offset(w - w * .32 - i * step, w - step)); // bottom run
    }
    for (var i = 0; i < per; i++) {
      out.add(Offset(step, w - w * .32 - i * step)); // left run
    }
    return out;
  }

  static Offset housePoint(Size s, int player, int i) {
    final w = s.width;
    final cx = player % 2 == 0 ? w * .14 : w * .86;
    final cy = player < 2 ? w * .14 : w * .86;
    final dx = (i % 2 == 0 ? -1 : 1) * w * .035;
    final dy = (i < 2 ? -1 : 1) * w * .035;
    return Offset(cx + dx, cy + dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final rect = Rect.fromLTWH(0, 0, w, w);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(18));
    canvas.drawRRect(rr, Paint()..shader = const LinearGradient(colors: [Color(0xFF1A1208), Color(0xFF0A0704)]).createShader(rect));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFFE8B84A),
    );

    // houses
    for (var p = 0; p < 4; p++) {
      final cx = p % 2 == 0 ? w * .14 : w * .86;
      final cy = p < 2 ? w * .14 : w * .86;
      final r = Rect.fromCenter(center: Offset(cx, cy), width: w * .24, height: w * .24);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..color = const [_house0, _house1, _house2, _house3][p]);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: w * .15, height: w * .15), const Radius.circular(8)),
        Paint()..color = const Color(0xFF120C06),
      );
    }

    // cross arms
    final arm = Paint()..color = const Color(0xFF241708);
    canvas.drawRect(Rect.fromLTWH(w * .30, 0, w * .40, w), arm);
    canvas.drawRect(Rect.fromLTWH(0, w * .30, w, w * .40), arm);
    canvas.drawRect(
      Rect.fromLTWH(w * .30, 0, w * .40, w),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x88E8B84A),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, w * .30, w, w * .40),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x88E8B84A),
    );

    // track cells
    final pts = trackPoints(size);
    for (final p in pts) {
      canvas.drawCircle(p, w * .026, Paint()..color = const Color(0xFF0B0806));
      canvas.drawCircle(
        p,
        w * .026,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFE8B84A),
      );
    }

    // centre star
    canvas.drawCircle(Offset(w / 2, w / 2), w * .10, Paint()..color = const Color(0xFF0B0806));
    canvas.drawCircle(
      Offset(w / 2, w / 2),
      w * .10,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xFFE8B84A),
    );
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final ang = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? w * .065 : w * .028;
      final p = Offset(w / 2 + r * math.cos(ang), w / 2 + r * math.sin(ang));
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFE8B84A));

    // marbles
    for (var pl = 0; pl < 4; pl++) {
      for (var i = 0; i < 4; i++) {
        final at = marbles[pl][i];
        if (at == trackLen) continue;
        final c = at < 0 ? housePoint(size, pl, i) : pts[at.clamp(0, pts.length - 1)];
        canvas.drawCircle(c, w * .022, Paint()..color = const [_house0, _house1, _house2, _house3][pl]);
        canvas.drawCircle(
          c,
          w * .022,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = const Color(0xFFFFF3C4),
        );
      }
    }
  }

  static const _house0 = Color(0xFF8A2222);
  static const _house1 = Color(0xFF1B3AC9);
  static const _house2 = Color(0xFF1E7B3A);
  static const _house3 = Color(0xFFB8860B);

  @override
  bool shouldRepaint(covariant _JacaroPainter old) => true;
}
