import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show gold, demo;

const _goldHi = Color(0xFFFFE9A8);
const _ink = Color(0xFF0B0906);

/// UNO, played inside the app: you against up to three bots. No betting —
/// the only coins are the small capped daily game reward.
class UnoScreen extends StatefulWidget {
  final String? roomId;
  const UnoScreen({super.key, this.roomId});
  @override
  State<UnoScreen> createState() => _UnoScreenState();
}

class _UnoCard {
  final String color; // r, g, b, y, wild
  final String value; // 0-9, skip, rev, draw2, wild, draw4
  const _UnoCard(this.color, this.value);

  Color get tint => switch (color) {
        'r' => const Color(0xFFD32F2F),
        'g' => const Color(0xFF388E3C),
        'b' => const Color(0xFF1976D2),
        'y' => const Color(0xFFF9A825),
        _ => const Color(0xFF212121),
      };

  String get label => switch (value) {
        'skip' => '⦸',
        'rev' => '⇄',
        'draw2' => '+2',
        'wild' => '★',
        'draw4' => '+4',
        _ => value,
      };

  bool fits(_UnoCard top, String currentColor) => color == 'wild' || color == currentColor || value == top.value;
}

class _UnoScreenState extends State<UnoScreen> {
  final math.Random _rnd = math.Random();
  List<_UnoCard> deck = [];
  List<List<_UnoCard>> hands = [[], [], [], []];
  List<_UnoCard> pile = [];
  int players = 3; // me + 2 bots
  int turn = 0;
  int dir = 1;
  String currentColor = 'r';
  bool busy = false;
  bool over = false;
  String msg = 'دورك · العب كارت من نفس اللون أو الرقم';
  int coins = 0;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    deck = [];
    for (final c in ['r', 'g', 'b', 'y']) {
      deck.add(_UnoCard(c, '0'));
      for (var n = 1; n <= 9; n++) {
        deck.add(_UnoCard(c, '$n'));
        deck.add(_UnoCard(c, '$n'));
      }
      for (final v in ['skip', 'rev', 'draw2']) {
        deck.add(_UnoCard(c, v));
        deck.add(_UnoCard(c, v));
      }
    }
    for (var i = 0; i < 4; i++) {
      deck.add(const _UnoCard('wild', 'wild'));
      deck.add(const _UnoCard('wild', 'draw4'));
    }
    deck.shuffle(_rnd);
    hands = List.generate(4, (_) => []);
    for (var i = 0; i < 7; i++) {
      for (var p = 0; p < players; p++) {
        hands[p].add(deck.removeLast());
      }
    }
    // first card: keep drawing until a plain number card
    var first = deck.removeLast();
    while (first.color == 'wild' || int.tryParse(first.value) == null) {
      deck.insert(0, first);
      first = deck.removeLast();
    }
    pile = [first];
    currentColor = first.color;
    turn = 0;
    dir = 1;
    over = false;
    msg = 'دورك · العب كارت من نفس اللون أو الرقم';
    setState(() {});
  }

  void _draw(int p, int n) {
    for (var i = 0; i < n; i++) {
      if (deck.isEmpty) {
        final top = pile.removeLast();
        deck = pile;
        pile = [top];
        deck.shuffle(_rnd);
      }
      if (deck.isNotEmpty) hands[p].add(deck.removeLast());
    }
  }

  void _next() {
    turn = (turn + dir + players) % players;
    if (!over) {
      setState(() {
        msg = turn == 0 ? 'دورك · العب كارت من نفس اللون أو الرقم' : 'دور الخصم…';
      });
      if (turn != 0) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted && !over && turn != 0) _bot();
        });
      }
    }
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
      final r = await Supabase.instance.client.rpc('game_reward', params: {'p_game': 'uno', 'p_won': true});
      final n = ((r as Map)['reward'] ?? 0) as num;
      if (mounted) {
        setState(() => coins = n.toInt());
        if (n > 0) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Directionality(textDirection: TextDirection.rtl, child: Text('مبروك! كسبت ${n.toInt()} كوينز 🪙')),
          ));
        }
      }
    } catch (_) {}
  }

  void _play(int p, int idx) {
    final c = hands[p][idx];
    hands[p].removeAt(idx);
    pile.add(c);
    if (c.color != 'wild') currentColor = c.color;
    if (hands[p].isEmpty) {
      _win(p);
      setState(() {});
      return;
    }
    var skip = false;
    switch (c.value) {
      case 'skip':
        skip = true;
      case 'rev':
        dir = -dir;
        if (players == 2) skip = true;
      case 'draw2':
        _draw((p + dir + players) % players, 2);
        skip = true;
      case 'draw4':
        _draw((p + dir + players) % players, 4);
        skip = true;
      case 'wild':
        if (p == 0) {
          _pickColor();
        } else {
          currentColor = _bestColor(p);
        }
    }
    setState(() {});
    if (skip) turn = (turn + dir + players) % players;
    _next();
  }

  String _bestColor(int p) {
    final counts = <String, int>{};
    for (final c in hands[p]) {
      if (c.color != 'wild') counts[c.color] = (counts[c.color] ?? 0) + 1;
    }
    if (counts.isEmpty) return 'r';
    final best = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return best.key;
  }

  Future<void> _pickColor() async {
    final c = await showDialog<String>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF1B1109),
          title: const Text('اختار اللون', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w900, color: _goldHi)),
          content: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (final e in [['r', const Color(0xFFD32F2F)], ['g', const Color(0xFF388E3C)], ['b', const Color(0xFF1976D2)], ['y', const Color(0xFFF9A825)]])
              GestureDetector(
                onTap: () => Navigator.pop(context, e[0] as String),
                child: Container(width: 46, height: 46, decoration: BoxDecoration(color: e[1] as Color, shape: BoxShape.circle, border: Border.all(color: _goldHi, width: 2))),
              ),
          ]),
        ),
      ),
    );
    currentColor = c ?? 'r';
    setState(() {});
  }

  void _bot() {
    if (over) return;
    final h = hands[turn];
    final top = pile.last;
    var idx = h.indexWhere((c) => c.fits(top, currentColor));
    if (idx < 0) {
      _draw(turn, 1);
      setState(() {});
      _next();
      return;
    }
    _play(turn, idx);
  }

  void _tapCard(int idx) {
    if (turn != 0 || over || busy) return;
    final c = hands[0][idx];
    if (!c.fits(pile.last, currentColor)) {
      setState(() => msg = 'الكارت ده مش مطابق — لازم نفس اللون أو نفس الرقم');
      return;
    }
    _play(0, idx);
  }

  void _drawMine() {
    if (turn != 0 || over) return;
    _draw(0, 1);
    setState(() {});
    _next();
  }

  Widget _card(_UnoCard c, {double w = 62, double h = 94, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: w,
        height: h,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.tint, Color.lerp(c.tint, Colors.black, .5)!]),
          border: Border.all(color: const Color(0xFFFFF3C4), width: 1.8),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.6), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        alignment: Alignment.center,
        child: Text(c.label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: c.value.length > 1 ? 20 : 26,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 5)],
            )),
      ),
    );
  }

  Widget _opponent(int p) {
    final names = ['أنت', 'روبوت ١', 'روبوت ٢', 'روبوت ٣'];
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: turn == p ? gold : const Color(0xFF2B4BE0),
          border: Border.all(color: _goldHi, width: 1.4),
        ),
        alignment: Alignment.center,
        child: Text(names[p].characters.first, style: const TextStyle(fontFamily: 'Cairo', color: _ink, fontWeight: FontWeight.w900)),
      ),
      const SizedBox(width: 6),
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(names[p], style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white, fontWeight: FontWeight.w800)),
        Text('${hands[p].length} كروت', style: const TextStyle(fontFamily: 'Cairo', fontSize: 9, color: Colors.white54)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final top = pile.last;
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
                  child: Text('أونو', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w900, color: _goldHi)),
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
                for (var p = 1; p < players; p++) _opponent(p),
              ]),
              Expanded(
                child: Center(
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    // draw pile
                    GestureDetector(
                      onTap: _drawMine,
                      child: Container(
                        width: 62,
                        height: 94,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: const Color(0xFF241708),
                          border: Border.all(color: gold, width: 1.6),
                        ),
                        alignment: Alignment.center,
                        child: const Text('UNO', style: TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w900, color: _goldHi)),
                      ),
                    ),
                    const SizedBox(width: 22),
                    // discard
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: switch (currentColor) {
                          'r' => const Color(0xFFD32F2F),
                          'g' => const Color(0xFF388E3C),
                          'b' => const Color(0xFF1976D2),
                          _ => const Color(0xFFF9A825),
                        }, width: 3),
                      ),
                      child: _card(top, w: 86, h: 128),
                    ),
                  ]),
                ),
              ),
              Text(msg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: _goldHi)),
              if (coins > 0)
                Text('+$coins كوين', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white70)),
              const SizedBox(height: 6),
              SizedBox(
                height: 104,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  children: [for (var i = 0; i < hands[0].length; i++) _card(hands[0][i], onTap: () => _tapCard(i))],
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _drawMine,
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(color: const Color(0xFF1B1208), borderRadius: BorderRadius.circular(14), border: Border.all(color: gold, width: 1.4)),
                      alignment: Alignment.center,
                      child: const Text('اسحب كارت', style: TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w900, color: _goldHi)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: _newGame,
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [Color(0xFFFFF3C4), Color(0xFFC98F22)]),
                        border: Border.all(color: gold, width: 1.4),
                      ),
                      alignment: Alignment.center,
                      child: const Text('لعبة جديدة', style: TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w900, color: _ink)),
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
}
