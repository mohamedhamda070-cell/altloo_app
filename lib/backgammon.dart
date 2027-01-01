import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show gold, demo;

const _goldHi = Color(0xFFFFE9A8);
const _ink = Color(0xFF0B0906);

/// طاولة (backgammon) inside the app: 24 points, 15 checkers each, dice,
/// hitting and bearing off — you against a bot. No betting.
class BackgammonScreen extends StatefulWidget {
  final String? roomId;
  const BackgammonScreen({super.key, this.roomId});
  @override
  State<BackgammonScreen> createState() => _BackgammonScreenState();
}

class _BackgammonScreenState extends State<BackgammonScreen> {
  final math.Random _rnd = math.Random();

  // +1 = my checkers, -1 = bot checkers. Index 0..23 are the points.
  // I move from 23 down to 0 and bear off below 0; the bot moves 0 up to 23.
  final List<int> points = List<int>.filled(24, 0);
  int myBar = 0;
  int botBar = 0;
  int myOff = 0;
  int botOff = 0;

  List<int> dice = [];
  bool rolled = false;
  bool over = false;
  String msg = 'دورك · ارمي الزهر';
  int? selected;
  int coins = 0;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    points.fillRange(0, 24, 0);
    // standard opening position
    points[23] = 2; // my checkers (white)
    points[5] = 5;
    points[12] = 5;
    points[7] = 3;
    points[0] = -2; // bot checkers (dark)
    points[18] = -5;
    points[11] = -5;
    points[16] = -3;
    myBar = 0;
    botBar = 0;
    myOff = 0;
    botOff = 0;
    dice = [];
    rolled = false;
    over = false;
    selected = null;
    coins = 0;
    msg = 'دورك · ارمي الزهر';
    setState(() {});
  }

  void _roll() {
    if (rolled || over) return;
    setState(() {
      dice = [1 + _rnd.nextInt(6), 1 + _rnd.nextInt(6)];
      rolled = true;
      msg = 'الزهر ${dice[0]} و ${dice[1]} · اختار حجر وحرّكه';
    });
  }

  bool _allHome() {
    if (myBar > 0) return false;
    for (var i = 6; i < 24; i++) {
      if (points[i] > 0) return false;
    }
    return true;
  }

  bool _canMove(int from, int steps) {
    final to = from - steps;
    if (to >= 0 && points[to] < -1) return false; // blocked by 2+ bot checkers
    if (to < 0 && !_allHome()) return false;
    return true;
  }

  void _tap(int p) {
    if (over || !rolled || dice.isEmpty) {
      setState(() => msg = 'ارمي الزهر الأول');
      return;
    }
    if (selected == null) {
      if (points[p] <= 0) {
        setState(() => msg = 'ده مش حجر من بتوعك');
        return;
      }
      setState(() {
        selected = p;
        msg = 'اختار الخطوة · الزهر ${dice.join(' و ')}';
      });
      return;
    }
    if (p == selected) {
      setState(() => selected = null);
      return;
    }
    final from = selected!;
    final diff = from - p;
    final idx = dice.indexOf(diff);
    if (idx < 0) {
      setState(() => msg = 'الحركة دي مش من الزهر (${dice.join(' أو ')})');
      return;
    }
    if (!_canMove(from, diff)) {
      setState(() => msg = 'الخانة دي مقفولة');
      return;
    }
    setState(() {
      points[from] -= 1;
      if (p >= 0) {
        if (points[p] == -1) {
          points[p] = 0;
          botBar += 1; // hit
        }
        points[p] += 1;
      } else {
        myOff += 1;
      }
      dice.removeAt(idx);
      selected = null;
      msg = dice.isEmpty ? 'دور الخصم…' : 'كمل · الزهر ${dice.join(' و ')}';
    });
    if (myOff >= 15) {
      _win(true);
      return;
    }
    if (dice.isEmpty) {
      _toBot();
    }
  }

  Future<void> _win(bool me) async {
    over = true;
    setState(() => msg = me ? 'كسبت! 🎉' : 'الخصم كسب — جرّب تاني');
    if (!me) return;
    try {
      if (demo) {
        setState(() => coins = 500);
        return;
      }
      final r = await Supabase.instance.client.rpc('game_reward', params: {'p_game': 'backgammon', 'p_won': true});
      final n = ((r as Map)['reward'] ?? 0) as num;
      if (mounted) setState(() => coins = n.toInt());
    } catch (_) {}
  }

  void _toBot() {
    setState(() {
      rolled = false;
      dice = [];
      msg = 'دور الخصم…';
    });
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted || over) return;
      _botTurn();
    });
  }

  void _botTurn() {
    if (over) return;
    var rolls = [1 + _rnd.nextInt(6), 1 + _rnd.nextInt(6)];
    // bot moves from low to high index (mirror of mine)
    var moved = false;
    for (final d in rolls) {
      for (var from = 0; from < 24; from++) {
        if (points[from] >= 0) continue;
        final to = from + d;
        if (to < 24 && points[to] > 1) continue;
        setState(() {
          points[from] += 1;
          if (to < 24) {
            if (points[to] == 1) {
              points[to] = 0;
              myBar += 1;
            }
            points[to] -= 1;
          } else {
            botOff += 1;
          }
        });
        moved = true;
        break;
      }
    }
    if (botOff >= 15) {
      _win(false);
      return;
    }
    if (!moved) {
      setState(() => msg = 'الخصم مالوش حركة');
    }
    setState(() {
      rolled = false;
      dice = [];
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
                  child: Text('طاولة', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w900, color: _goldHi)),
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
                Text('أنت · خرج $myOff/15', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: Colors.white70, fontWeight: FontWeight.w800)),
                Text('روبوت · خرج $botOff/15', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: Colors.white38, fontWeight: FontWeight.w800)),
              ]),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1.05,
                    child: GestureDetector(
                      onTapUp: (d) {
                        final box = context.findRenderObject() as RenderBox?;
                        if (box == null) return;
                        final p = _pointUnder(d.localPosition, box.size);
                        if (p != null) _tap(p);
                      },
                      child: CustomPaint(painter: _BackgammonPainter(points, selected)),
                    ),
                  ),
                ),
              ),
              Text(msg, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: _goldHi)),
              if (coins > 0) Text('+$coins كوين', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white70)),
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
                      child: Text(rolled ? 'الزهر: ${dice.join(' · ')}' : 'ارمي الزهر',
                          style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w900, color: _ink)),
                    ),
                  ),
                ),
                if (_allHome()) ...[
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _tap(-1),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: const Color(0xFF1B1208), borderRadius: BorderRadius.circular(14), border: Border.all(color: gold, width: 1.4)),
                      alignment: Alignment.center,
                      child: const Text('اخرّج حجر', style: TextStyle(fontFamily: 'Cairo', fontSize: 13, fontWeight: FontWeight.w900, color: _goldHi)),
                    ),
                  ),
                ],
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  int? _pointUnder(Offset p, Size size) {
    final w = size.width;
    final triW = w / 12;
    final triH = w * .40;
    final top = p.dy < w * .5;
    var col = (p.dx / triW).floor().clamp(0, 11);
    // bottom row runs right-to-left like a real board
    final idx = top ? col : 23 - col;
    if (p.dy > triH && p.dy < w * .5 - triH + triH) {
      // ignore the middle bar
    }
    return idx.clamp(0, 23);
  }
}

class _BackgammonPainter extends CustomPainter {
  final List<int> points;
  final int? selected;
  _BackgammonPainter(this.points, this.selected);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final board = Rect.fromLTWH(0, 0, w, h);
    final rr = RRect.fromRectAndRadius(board, const Radius.circular(18));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A2610), Color(0xFF1A1208)])
            .createShader(board),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFFE8B84A),
    );

    final barW = w * .06;
    canvas.drawRect(Rect.fromLTWH(w / 2 - barW / 2, 0, barW, h), Paint()..color = const Color(0xFF120C06));

    final triW = (w - barW) / 12;
    final triH = h * .42;
    final colors = [const Color(0xFF8A2222), const Color(0xFF1E1E22)];

    void triangle(int i, bool top) {
      final x = i < 6 ? i * triW : w / 2 + barW / 2 + (i - 6) * triW;
      final path = Path();
      if (top) {
        path.moveTo(x, 0);
        path.lineTo(x + triW, 0);
        path.lineTo(x + triW / 2, triH);
      } else {
        path.moveTo(x, h);
        path.lineTo(x + triW, h);
        path.lineTo(x + triW / 2, h - triH);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = colors[i % 2]);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9
          ..color = const Color(0x55E8B84A),
      );
    }

    for (var i = 0; i < 12; i++) {
      triangle(i, true);
      triangle(i, false);
    }

    void checker(Offset c, bool mine, bool hi) {
      final r = triW * .30;
      canvas.drawCircle(c, r, Paint()..color = mine ? const Color(0xFFE8B84A) : const Color(0xFF2B4BE0));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = hi ? 2.6 : 1.4
          ..color = hi ? Colors.white : const Color(0xFFFFE9A8),
      );
    }

    for (var i = 0; i < 24; i++) {
      final n = points[i];
      if (n == 0) continue;
      final top = i < 12;
      final col = i < 12 ? i : 23 - i;
      final x = (col < 6 ? col * triW : w / 2 + barW / 2 + (col - 6) * triW) + triW / 2;
      final count = n.abs();
      for (var k = 0; k < count; k++) {
        final y = top ? triH - triW * .34 - k * triW * .62 : h - triH + triW * .34 + k * triW * .62;
        checker(Offset(x, y), n > 0, selected == i);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BackgammonPainter old) => true;
}
