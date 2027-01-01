import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show gold, demo;

const _goldHi = Color(0xFFFFE9A8);
const _ink = Color(0xFF0B0906);

/// دومينو — double-six dominoes against a bot, played inside the app.
/// No betting: the only coins are the capped daily game reward.
class DominoScreen extends StatefulWidget {
  final String? roomId;
  const DominoScreen({super.key, this.roomId});
  @override
  State<DominoScreen> createState() => _DominoScreenState();
}

class _DominoScreenState extends State<DominoScreen> {
  final math.Random _rnd = math.Random();
  List<List<int>> boneyard = [];
  List<List<int>> mine = [];
  List<List<int>> bot = [];
  List<List<int>> chain = []; // tiles in order, [a,b] as laid
  bool myTurn = true; // true = my turn
  bool over = false;
  String msg = 'دورك · العب قطعة من طرفي السلسلة';
  int coins = 0;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    boneyard = [];
    for (var a = 0; a <= 6; a++) {
      for (var b = a; b <= 6; b++) {
        boneyard.add([a, b]);
      }
    }
    boneyard.shuffle(_rnd);
    mine = [for (var i = 0; i < 7; i++) boneyard.removeLast()];
    bot = [for (var i = 0; i < 7; i++) boneyard.removeLast()];
    chain = [];
    // find a starting double for a fairer opening, else the highest tile
    final dbl = mine.indexWhere((t) => t[0] == t[1]);
    if (dbl >= 0) {
      chain.add(mine.removeAt(dbl));
    } else {
      mine.sort((x, y) => (y[0] + y[1]).compareTo(x[0] + x[1]));
      chain.add(mine.removeAt(0));
    }
    myTurn = true;
    over = false;
    coins = 0;
    msg = 'دورك · العب قطعة من طرفي السلسلة';
    setState(() {});
  }

  int get leftEnd => chain.first[0];
  int get rightEnd => chain.last[1];

  bool _fits(List<int> t) => t[0] == leftEnd || t[1] == leftEnd || t[0] == rightEnd || t[1] == rightEnd;

  void _play(int idx, {bool left = false}) {
    final t = mine.removeAt(idx);
    if (t[0] == leftEnd || t[1] == leftEnd) {
      chain.insert(0, t[1] == leftEnd ? [t[0], t[1]] : [t[1], t[0]]);
    } else {
      chain.add(t[0] == rightEnd ? [t[0], t[1]] : [t[1], t[0]]);
    }
    if (mine.isEmpty) {
      _win(true);
      setState(() {});
      return;
    }
    _toBot();
  }

  Future<void> _win(bool meWon) async {
    over = true;
    setState(() => msg = meWon ? 'كسبت! 🎉' : 'الخصم كسب — جرّب تاني');
    if (!meWon) return;
    try {
      if (demo) {
        setState(() => coins = 500);
        return;
      }
      final r = await Supabase.instance.client.rpc('game_reward', params: {'p_game': 'domino', 'p_won': true});
      final n = ((r as Map)['reward'] ?? 0) as num;
      if (mounted) setState(() => coins = n.toInt());
    } catch (_) {}
  }

  void _toBot() {
    setState(() {
      myTurn = false;
      msg = 'دور الخصم…';
    });
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted || over) return;
      _botPlay();
    });
  }

  void _botPlay() {
    final idx = bot.indexWhere(_fits);
    if (idx < 0) {
      if (boneyard.isNotEmpty) bot.add(boneyard.removeLast());
      _toMe();
      return;
    }
    final t = bot.removeAt(idx);
    if (t[0] == leftEnd || t[1] == leftEnd) {
      chain.insert(0, t[1] == leftEnd ? [t[0], t[1]] : [t[1], t[0]]);
    } else {
      chain.add(t[0] == rightEnd ? [t[0], t[1]] : [t[1], t[0]]);
    }
    if (bot.isEmpty) {
      _win(false);
      return;
    }
    _toMe();
  }

  void _toMe() {
    setState(() {
      myTurn = true;
      msg = 'دورك · العب قطعة من طرفي السلسلة';
    });
  }

  void _drawTile() {
    if (!myTurn || over) return;
    if (boneyard.isEmpty) {
      setState(() => msg = 'مفيش قطع تانية · مرّر الدور');
      return;
    }
    setState(() {
      mine.add(boneyard.removeLast());
      msg = 'سحبت قطعة';
    });
  }

  void _pass() {
    if (!myTurn || over) return;
    setState(() {
      msg = 'مرّرت الدور';
    });
    _toBot();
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
                  child: Text('دومينو', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w900, color: _goldHi)),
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
              Row(children: [
                Container(width: 30, height: 30, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF2B4BE0), border: Border.all(color: _goldHi, width: 1.3))),
                const SizedBox(width: 7),
                Text('روبوت · عنده ${bot.length} قطع', style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('${boneyard.length} في السحب', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white38)),
              ]),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const RadialGradient(colors: [Color(0xFF2A1B0B), Color(0xFF0D0803)]),
                    border: Border.all(color: gold, width: 2),
                    boxShadow: [BoxShadow(color: gold.withOpacity(.26), blurRadius: 18)],
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 2,
                      runSpacing: 6,
                      children: [
                        for (var i = 0; i < chain.length; i++)
                          Transform.rotate(
                            angle: i.isEven ? 0 : math.pi / 2,
                            child: _tile(chain[i][0], chain[i][1], 62, 30),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Text(msg, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: _goldHi)),
              if (coins > 0) Text('+$coins كوين', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white70)),
              const SizedBox(height: 6),
              SizedBox(
                height: 62,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  children: [
                    for (var i = 0; i < mine.length; i++)
                      GestureDetector(
                        onTap: () {
                          if (!myTurn || over) return;
                          if (!_fits(mine[i])) {
                            setState(() => msg = 'القطعة دي مش بتنطبق على أي طرف');
                            return;
                          }
                          _play(i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _tile(mine[i][0], mine[i][1], 54, 28, highlight: _fits(mine[i])),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _drawTile,
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(color: const Color(0xFF1B1208), borderRadius: BorderRadius.circular(14), border: Border.all(color: gold, width: 1.4)),
                      alignment: Alignment.center,
                      child: const Text('اسحب قطعة', style: TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w900, color: _goldHi)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: _pass,
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [Color(0xFFFFF3C4), Color(0xFFC98F22)]),
                        border: Border.all(color: gold, width: 1.4),
                      ),
                      alignment: Alignment.center,
                      child: const Text('مرّر الدور', style: TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w900, color: _ink)),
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

  Widget _tile(int a, int b, double w, double h, {bool highlight = false}) => SizedBox(
        width: w,
        height: h,
        child: CustomPaint(painter: _DominoPainter(a, b, highlight)),
      );
}

class _DominoPainter extends CustomPainter {
  final int a, b;
  final bool highlight;
  _DominoPainter(this.a, this.b, this.highlight);

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A2118), Color(0xFF0B0806)])
            .createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlight ? 2 : 1.3
        ..color = highlight ? const Color(0xFFFFF3C4) : const Color(0xFFE8B84A),
    );
    final vertical = size.width > size.height;
    canvas.drawLine(
      vertical ? Offset(size.width / 2, 4) : Offset(4, size.height / 2),
      vertical ? Offset(size.width / 2, size.height - 4) : Offset(size.width - 4, size.height / 2),
      Paint()
        ..color = const Color(0x66E8B84A)
        ..strokeWidth = 1,
    );
    _pips(size, a, vertical ? Rect.fromLTWH(0, 0, size.width / 2, size.height) : Rect.fromLTWH(0, 0, size.width, size.height / 2), canvas);
    _pips(size, b, vertical ? Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height) : Rect.fromLTWH(0, size.height / 2, size.width, size.height / 2), canvas);
  }

  void _pips(Size size, int n, Rect r, Canvas canvas) {
    if (n == 0) return;
    final p = Paint()..color = const Color(0xFFFFE9A8);
    final cx = r.center.dx, cy = r.center.dy;
    final dx = r.width * .24, dy = r.height * .24;
    final rad = math.min(r.width, r.height) * .075;
    final pts = <Offset>[
      Offset(cx - dx, cy - dy),
      Offset(cx + dx, cy - dy),
      Offset(cx - dx, cy + dy),
      Offset(cx + dx, cy + dy),
      Offset(cx, cy),
      Offset(cx - dx, cy),
      Offset(cx + dx, cy),
      Offset(cx, cy - dy),
      Offset(cx, cy + dy),
    ];
    final order = switch (n) {
      1 => [4],
      2 => [0, 3],
      3 => [0, 4, 3],
      4 => [0, 1, 2, 3],
      5 => [0, 1, 2, 3, 4],
      6 => [0, 1, 2, 3, 5, 6],
      _ => [0, 1, 2, 3, 5, 6, 8],
    };
    for (final i in order) {
      canvas.drawCircle(pts[i], rad, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DominoPainter old) => old.a != a || old.b != b || old.highlight != highlight;
}
