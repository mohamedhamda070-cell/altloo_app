import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show gold, demo;

const _goldHi = Color(0xFFFFE9A8);
const _ink = Color(0xFF0B0906);

/// شطرنج inside the app: full piece movement, captures and promotion-free
/// play against a bot. Castling, en passant and check rules are not enforced
/// yet — capturing the king ends the game. No betting.
class ChessScreen extends StatefulWidget {
  final String? roomId;
  const ChessScreen({super.key, this.roomId});
  @override
  State<ChessScreen> createState() => _ChessScreenState();
}

class _ChessScreenState extends State<ChessScreen> {
  final math.Random _rnd = math.Random();
  // board[r][c]; uppercase = mine (white), lowercase = bot (black)
  late List<List<String>> b;
  bool myTurn = true;
  bool over = false;
  String msg = 'دورك · حرّك أي قطعة بيضة';
  int? selR, selC;
  List<List<int>> targets = [];
  int coins = 0;

  static const _glyph = {
    'K': '♔', 'Q': '♕', 'R': '♖', 'B': '♗', 'N': '♘', 'P': '♙',
    'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟',
  };

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    b = [
      ['r', 'n', 'b', 'q', 'k', 'b', 'n', 'r'],
      ['p', 'p', 'p', 'p', 'p', 'p', 'p', 'p'],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['', '', '', '', '', '', '', ''],
      ['P', 'P', 'P', 'P', 'P', 'P', 'P', 'P'],
      ['R', 'N', 'B', 'Q', 'K', 'B', 'N', 'R'],
    ];
    myTurn = true;
    over = false;
    selR = null;
    selC = null;
    targets = [];
    coins = 0;
    msg = 'دورك · حرّك أي قطعة بيضة';
    setState(() {});
  }

  bool _mine(String p) => p.isNotEmpty && p == p.toUpperCase();
  bool _bot(String p) => p.isNotEmpty && p == p.toLowerCase();

  bool _inside(int r, int c) => r >= 0 && r < 8 && c >= 0 && c < 8;

  List<List<int>> _movesFor(int r, int c) {
    final p = b[r][c];
    final low = p.toLowerCase();
    final out = <List<int>>[];

    void add(int rr, int cc) {
      if (!_inside(rr, cc)) return;
      final t = b[rr][cc];
      if (_mine(t) && _mine(p)) return;
      if (_bot(t) && _bot(p)) return;
      out.add([rr, cc]);
    }

    bool empty(int rr, int cc) => _inside(rr, cc) && b[rr][cc].isEmpty;

    switch (low) {
      case 'p':
        final dir = _mine(p) ? -1 : 1;
        if (empty(r + dir, c)) {
          out.add([r + dir, c]);
          final startRow = _mine(p) ? 6 : 1;
          if (r == startRow && empty(r + 2 * dir, c)) out.add([r + 2 * dir, c]);
        }
        for (final dc in [-1, 1]) {
          final rr = r + dir, cc = c + dc;
          if (_inside(rr, cc) && b[rr][cc].isNotEmpty) {
            final t = b[rr][cc];
            if ((_mine(p) && _bot(t)) || (_bot(p) && _mine(t))) out.add([rr, cc]);
          }
        }
        break;
      case 'n':
        for (final d in [
          [-2, -1], [-2, 1], [-1, -2], [-1, 2], [1, -2], [1, 2], [2, -1], [2, 1]
        ]) {
          add(r + d[0], c + d[1]);
        }
        break;
      case 'k':
        for (final d in [
          [-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]
        ]) {
          add(r + d[0], c + d[1]);
        }
        break;
      case 'b':
        for (final d in [
          [-1, -1], [-1, 1], [1, -1], [1, 1]
        ]) {
          var rr = r + d[0], cc = c + d[1];
          while (_inside(rr, cc)) {
            if (b[rr][cc].isEmpty) {
              out.add([rr, cc]);
            } else {
              final t = b[rr][cc];
              if ((_mine(p) && _bot(t)) || (_bot(p) && _mine(t))) out.add([rr, cc]);
              break;
            }
            rr += d[0];
            cc += d[1];
          }
        }
        break;
      case 'r':
        for (final d in [
          [-1, 0], [1, 0], [0, -1], [0, 1]
        ]) {
          var rr = r + d[0], cc = c + d[1];
          while (_inside(rr, cc)) {
            if (b[rr][cc].isEmpty) {
              out.add([rr, cc]);
            } else {
              final t = b[rr][cc];
              if ((_mine(p) && _bot(t)) || (_bot(p) && _mine(t))) out.add([rr, cc]);
              break;
            }
            rr += d[0];
            cc += d[1];
          }
        }
        break;
      case 'q':
        for (final d in [
          [-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]
        ]) {
          var rr = r + d[0], cc = c + d[1];
          while (_inside(rr, cc)) {
            if (b[rr][cc].isEmpty) {
              out.add([rr, cc]);
            } else {
              final t = b[rr][cc];
              if ((_mine(p) && _bot(t)) || (_bot(p) && _mine(t))) out.add([rr, cc]);
              break;
            }
            rr += d[0];
            cc += d[1];
          }
        }
        break;
    }
    return out;
  }

  void _tap(int r, int c) {
    if (over || !myTurn) return;
    final p = b[r][c];
    if (_mine(p)) {
      setState(() {
        selR = r;
        selC = c;
        targets = _movesFor(r, c);
        msg = 'اختار الخانة اللي عايز تروحها';
      });
      return;
    }
    if (selR == null) {
      setState(() => msg = 'اختار قطعة من بتوعك الأول');
      return;
    }
    final ok = targets.any((t) => t[0] == r && t[1] == c);
    if (!ok) {
      setState(() => msg = 'الحركة دي مش مسموحة للقطعة دي');
      return;
    }
    _apply(selR!, selC!, r, c, mine: true);
  }

  void _apply(int fr, int fc, int tr, int tc, {required bool mine}) {
    final captured = b[tr][tc];
    setState(() {
      b[tr][tc] = b[fr][fc];
      b[fr][fc] = '';
      selR = null;
      selC = null;
      targets = [];
    });
    if (captured.toLowerCase() == 'k') {
      _win(mine);
      return;
    }
    if (mine) {
      myTurn = false;
      setState(() => msg = 'دور الخصم…');
      Future.delayed(const Duration(milliseconds: 650), () {
        if (mounted && !over) _botMove();
      });
    } else {
      myTurn = true;
      setState(() => msg = 'دورك · حرّك أي قطعة بيضة');
    }
  }

  void _botMove() {
    final options = <List<int>>[];
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        if (!_bot(b[r][c])) continue;
        for (final t in _movesFor(r, c)) {
          options.add([r, c, t[0], t[1], b[t[0]][t[1]].isNotEmpty ? 1 : 0]);
        }
      }
    }
    if (options.isEmpty) {
      _win(true);
      return;
    }
    options.sort((x, y) => (y[4] as int).compareTo(x[4] as int));
    final best = options.first;
    _apply(best[0], best[1], best[2], best[3], mine: false);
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
      final r = await Supabase.instance.client.rpc('game_reward', params: {'p_game': 'chess', 'p_won': true});
      final n = ((r as Map)['reward'] ?? 0) as num;
      if (mounted) setState(() => coins = n.toInt());
    } catch (_) {}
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
                  child: Text('شطرنج', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w900, color: _goldHi)),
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
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: gold, width: 3),
                        boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 18)],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Column(children: [
                          for (var r = 0; r < 8; r++)
                            Expanded(
                              child: Row(children: [
                                for (var c = 0; c < 8; c++)
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _tap(r, c),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: (r + c).isEven ? const Color(0xFF2A1F14) : const Color(0xFF120C06),
                                          border: (selR == r && selC == c)
                                              ? Border.all(color: _goldHi, width: 2)
                                              : (targets.any((t) => t[0] == r && t[1] == c) ? Border.all(color: const Color(0x88FFE9A8), width: 1) : null),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          _glyph[b[r][c]] ?? '',
                                          style: TextStyle(
                                            fontSize: 27,
                                            height: 1,
                                            color: _mine(b[r][c]) ? Colors.white : const Color(0xFFFFE9A8),
                                            shadows: const [Shadow(color: Colors.black87, blurRadius: 4)],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ]),
                            ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
              Text(msg, style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: _goldHi)),
              if (coins > 0) Text('+$coins كوين', style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white70)),
            ]),
          ),
        ),
      ),
    );
  }
}
