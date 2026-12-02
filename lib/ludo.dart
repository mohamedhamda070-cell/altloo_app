import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show gold, card;

/// Online Ludo, played inside the app. Dice are rolled on the server;
/// moves are validated against the stored turn before they are written.
const List<Color> ludoCols = [
  Color(0xFFC62828),
  Color(0xFF2E6FD6),
  Color(0xFF1FA35A),
  Color(0xFFD9A845),
];

const List<List<int>> ludoRing = [
  [1, 6],
  [2, 6],
  [3, 6],
  [4, 6],
  [5, 6],
  [6, 5],
  [6, 4],
  [6, 3],
  [6, 2],
  [6, 1],
  [6, 0],
  [7, 0],
  [8, 0],
  [8, 1],
  [8, 2],
  [8, 3],
  [8, 4],
  [8, 5],
  [9, 6],
  [10, 6],
  [11, 6],
  [12, 6],
  [13, 6],
  [14, 6],
  [14, 7],
  [14, 8],
  [13, 8],
  [12, 8],
  [11, 8],
  [10, 8],
  [9, 8],
  [8, 9],
  [8, 10],
  [8, 11],
  [8, 12],
  [8, 13],
  [8, 14],
  [7, 14],
  [6, 14],
  [6, 13],
  [6, 12],
  [6, 11],
  [6, 10],
  [6, 9],
  [5, 8],
  [4, 8],
  [3, 8],
  [2, 8],
  [1, 8],
  [0, 8],
  [0, 7],
  [0, 6],
];

const List<int> ludoStarts = [0, 13, 26, 39];
const Set<int> ludoSafe = {0, 8, 13, 21, 26, 34, 39, 47};

const List<List<List<int>>> ludoHomeCols = [
  [
    [1, 7],
    [2, 7],
    [3, 7],
    [4, 7],
    [5, 7],
  ],
  [
    [7, 1],
    [7, 2],
    [7, 3],
    [7, 4],
    [7, 5],
  ],
  [
    [13, 7],
    [12, 7],
    [11, 7],
    [10, 7],
    [9, 7],
  ],
  [
    [7, 13],
    [7, 12],
    [7, 11],
    [7, 10],
    [7, 9],
  ],
];

const List<List<List<double>>> ludoBaseSlots = [
  [
    [1.5, 1.5],
    [3.5, 1.5],
    [1.5, 3.5],
    [3.5, 3.5],
  ],
  [
    [10.5, 1.5],
    [12.5, 1.5],
    [10.5, 3.5],
    [12.5, 3.5],
  ],
  [
    [10.5, 10.5],
    [12.5, 10.5],
    [10.5, 12.5],
    [12.5, 12.5],
  ],
  [
    [1.5, 10.5],
    [3.5, 10.5],
    [1.5, 12.5],
    [3.5, 12.5],
  ],
];

const List<List<int>> ludoPads = [
  [0, 0],
  [9, 0],
  [9, 9],
  [0, 9],
];

class LudoSeat {
  final int i;
  final String? uid;
  final String name;
  final String avatar;
  final bool bot;
  LudoSeat({
    required this.i,
    this.uid,
    required this.name,
    required this.avatar,
    required this.bot,
  });

  factory LudoSeat.fromJson(Map<String, dynamic> j) => LudoSeat(
    i: (j['i'] as num?)?.toInt() ?? 0,
    uid: j['uid'] as String?,
    name: (j['name'] as String?) ?? 'لاعب',
    avatar: (j['avatar'] as String?) ?? '',
    bot: j['bot'] == true,
  );
}

class LudoGame {
  final String id;
  final String code;
  final String status;
  final List<LudoSeat> seats;
  final List<List<int>> tokens;
  final int turn;
  final int? dice;
  final int? winner;
  final List<String> log;

  LudoGame({
    required this.id,
    required this.code,
    required this.status,
    required this.seats,
    required this.tokens,
    required this.turn,
    required this.dice,
    required this.winner,
    required this.log,
  });

  factory LudoGame.fromJson(Map<String, dynamic> j) {
    final rawSeats = (j['seats'] as List?) ?? const [];
    final rawTok = (j['tokens'] as List?) ?? const [];
    final toks = <List<int>>[];
    for (final row in rawTok) {
      toks.add([for (final v in (row as List)) (v as num).toInt()]);
    }
    while (toks.length < 4) {
      toks.add([-1, -1, -1, -1]);
    }
    return LudoGame(
      id: j['id'] as String,
      code: (j['code'] as String?) ?? '',
      status: (j['status'] as String?) ?? 'lobby',
      seats: [
        for (final s in rawSeats)
          LudoSeat.fromJson(Map<String, dynamic>.from(s as Map)),
      ],
      tokens: toks,
      turn: (j['turn'] as num?)?.toInt() ?? 0,
      dice: (j['dice'] as num?)?.toInt(),
      winner: (j['winner'] as num?)?.toInt(),
      log: [for (final l in ((j['log'] as List?) ?? const [])) l.toString()],
    );
  }

  int get filled => seats.length;
  bool get playing => status == 'playing';
  bool get done => status == 'done';
}

class LudoRules {
  static bool onRing(int r) => r >= 0 && r <= 50;
  static int absCell(int seat, int r) => (ludoStarts[seat] + r) % 52;

  static List<int> legal(List<int> t, int d) {
    final out = <int>[];
    for (var k = 0; k < 4; k++) {
      final r = t[k];
      if (r == 56) continue;
      if (r == -1) {
        if (d == 6) out.add(k);
        continue;
      }
      if (r + d <= 56) out.add(k);
    }
    return out;
  }

  /// Returns [allTokens, captured, finished] after the move.
  static List<dynamic> apply(List<List<int>> all, int seat, int tok, int d) {
    final tokens = [
      for (final row in all) [...row],
    ];
    final me = tokens[seat];
    final r = me[tok];
    var captured = 0;
    if (r == -1) {
      me[tok] = 0;
    } else {
      final nr = r + d;
      me[tok] = nr;
      if (nr <= 50) {
        final abs = absCell(seat, nr);
        if (!ludoSafe.contains(abs)) {
          for (var s = 0; s < 4; s++) {
            if (s == seat) continue;
            for (var k = 0; k < 4; k++) {
              final o = tokens[s][k];
              if (onRing(o) && absCell(s, o) == abs) {
                tokens[s][k] = -1;
                captured++;
              }
            }
          }
        }
      }
    }
    final finished = tokens[seat].where((x) => x == 56).length;
    return [tokens, captured, finished];
  }

  static String nameOf(LudoGame g, int seat) =>
      seat < g.seats.length ? g.seats[seat].name : 'لاعب ${seat + 1}';
}

class LudoScreen extends StatefulWidget {
  final String? roomId;
  final bool demo;
  const LudoScreen({super.key, this.roomId, this.demo = false});

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

class _LudoScreenState extends State<LudoScreen> {
  LudoGame? g;
  String? myUid;
  int mySeat = -1;
  bool busy = false;
  String? err;
  Timer? poll;
  bool botRunning = false;
  String _lastSig = '';
  final _codeCtl = TextEditingController();

  SupabaseClient get sb => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    if (widget.demo) {
      g = _demoGame();
      mySeat = 0;
      myUid = 'demo';
    } else {
      _boot();
    }
  }

  @override
  void dispose() {
    poll?.cancel();
    _codeCtl.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    try {
      myUid = sb.auth.currentUser?.id;
      if (widget.roomId != null) {
        final r = await sb.rpc('ludo_room', params: {'p_room': widget.roomId});
        if (r != null) {
          _set(LudoGame.fromJson(Map<String, dynamic>.from(r as Map)));
          return;
        }
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => err = 'مش قادر أوصل للسيرفر');
    }
  }

  void _set(LudoGame ng) {
    if (!mounted) return;
    setState(() {
      g = ng;
      mySeat = -1;
      for (final s in ng.seats) {
        if (s.uid != null && s.uid == myUid) mySeat = s.i;
      }
      err = null;
    });
    _startPoll();
    _maybeBots();
  }

  void _startPoll() {
    poll?.cancel();
    if (widget.demo) return;
    poll = Timer.periodic(
      const Duration(milliseconds: 1300),
      (_) => _refresh(),
    );
  }

  String _sig(LudoGame ng) =>
      '${ng.turn}|${ng.dice}|${ng.status}|${ng.tokens}|${ng.seats.length}|${ng.winner}';

  Future<void> _refresh() async {
    final cur = g;
    if (cur == null || widget.demo) return;
    try {
      final r = await sb.rpc('ludo_state', params: {'p_game': cur.id});
      if (r == null) return;
      final ng = LudoGame.fromJson(Map<String, dynamic>.from(r as Map));
      if (_sig(ng) == _lastSig) return;
      _lastSig = _sig(ng);
      if (mounted) {
        setState(() {
          g = ng;
          for (final s in ng.seats) {
            if (s.uid != null && s.uid == myUid) mySeat = s.i;
          }
        });
      }
      _maybeBots();
    } catch (_) {}
  }

  Future<LudoGame?> _call(String fn, Map<String, dynamic> params) async {
    try {
      final r = await sb.rpc(fn, params: params);
      if (r == null) return null;
      final ng = LudoGame.fromJson(Map<String, dynamic>.from(r as Map));
      _lastSig = _sig(ng);
      if (mounted) {
        setState(() {
          g = ng;
          for (final s in ng.seats) {
            if (s.uid != null && s.uid == myUid) mySeat = s.i;
          }
          err = null;
        });
      }
      _startPoll();
      _maybeBots();
      return ng;
    } catch (e) {
      if (mounted) setState(() => err = _friendly(e.toString()));
      return null;
    }
  }

  String _friendly(String m) {
    if (m.contains('stale move')) return 'الدور اتغيّر، استنى ثانية';
    if (m.contains('not your turn')) return 'مش دورك';
    if (m.contains('full')) return 'اللعبة كاملة ٤ لاعبين';
    if (m.contains('game started')) return 'اللعبة بدأت خلاص';
    if (m.contains('login required')) return 'لازم تسجل دخول';
    return 'حصلت مشكلة، جرّب تاني';
  }

  Future<void> _newGame() async {
    setState(() => busy = true);
    await _call('ludo_new', {
      'p_room': widget.roomId,
      'p_name': 'لاعب',
      'p_avatar': '',
    });
    setState(() => busy = false);
  }

  Future<void> _joinByCode() async {
    final code = _codeCtl.text.trim().toUpperCase();
    if (code.length < 4) {
      setState(() => err = 'اكتب الكود كامل');
      return;
    }
    setState(() => busy = true);
    try {
      final r = await sb.rpc('ludo_by_code', params: {'p_code': code});
      if (r == null) {
        setState(() {
          err = 'مفيش لعبة بالكود ده';
          busy = false;
        });
        return;
      }
      final ng = LudoGame.fromJson(Map<String, dynamic>.from(r as Map));
      _set(ng);
      await _call('ludo_join', {
        'p_game': ng.id,
        'p_name': 'لاعب',
        'p_avatar': '',
      });
    } catch (e) {
      if (mounted) setState(() => err = 'مفيش لعبة بالكود ده');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _fillBots() async {
    final cur = g;
    if (cur == null) return;
    setState(() => busy = true);
    await _call('ludo_bots', {'p_game': cur.id});
    setState(() => busy = false);
  }

  Future<void> _start() async {
    final cur = g;
    if (cur == null) return;
    setState(() => busy = true);
    if (cur.filled < 4) await _call('ludo_bots', {'p_game': cur.id});
    await _call('ludo_start', {'p_game': cur.id});
    setState(() => busy = false);
  }

  List<String> _pushLog(LudoGame gg, String line) {
    final l = [...gg.log, line];
    return l.length > 5 ? l.sublist(l.length - 5) : l;
  }

  Future<void> _roll() async {
    final cur = g;
    if (cur == null || busy || mySeat < 0) return;
    setState(() => busy = true);
    final ng = await _call('ludo_roll', {'p_game': cur.id, 'p_seat': mySeat});
    setState(() => busy = false);
    if (ng == null) return;
    final d = ng.dice;
    if (d == null) return;
    final legal = LudoRules.legal(ng.tokens[mySeat], d);
    if (legal.isEmpty) {
      await _call('ludo_push', {
        'p_game': ng.id,
        'p_seat': mySeat,
        'p_tokens': ng.tokens,
        'p_dice': d,
        'p_turn': (mySeat + 1) % 4,
        'p_winner': null,
        'p_log': _pushLog(
          ng,
          '${LudoRules.nameOf(ng, mySeat)} رمى $d ومفيش حركة',
        ),
      });
    } else if (legal.length == 1) {
      await _move(legal.first);
    }
  }

  Future<void> _move(int tok) async {
    final cur = g;
    if (cur == null || busy || mySeat < 0) return;
    final d = cur.dice;
    if (d == null) return;
    final legal = LudoRules.legal(cur.tokens[mySeat], d);
    if (!legal.contains(tok)) return;
    setState(() => busy = true);
    final res = LudoRules.apply(cur.tokens, mySeat, tok, d);
    final tokens = res[0] as List<List<int>>;
    final captured = res[1] as int;
    final finished = res[2] as int;
    final extra = d == 6 || captured > 0;
    final won = finished == 4 ? mySeat : null;
    var line = '${LudoRules.nameOf(cur, mySeat)} رمى $d';
    if (captured > 0) line += ' وأكل $captured';
    if (won != null) line = '${LudoRules.nameOf(cur, mySeat)} كسب اللعبة';
    await _call('ludo_push', {
      'p_game': cur.id,
      'p_seat': mySeat,
      'p_tokens': tokens,
      'p_dice': extra ? null : d,
      'p_turn': won != null || extra ? mySeat : (mySeat + 1) % 4,
      'p_winner': won,
      'p_log': _pushLog(cur, line),
    });
    setState(() => busy = false);
  }

  /// Bots fill empty seats and play themselves; the host's client drives them.
  Future<void> _maybeBots() async {
    if (widget.demo || botRunning) return;
    final cur = g;
    if (cur == null || !cur.playing || cur.done) return;
    if (mySeat != 0) return;
    final seat = cur.turn;
    if (seat >= cur.seats.length || !cur.seats[seat].bot) return;
    botRunning = true;
    try {
      await Future.delayed(const Duration(milliseconds: 800));
      final rolled = await _call('ludo_roll', {
        'p_game': cur.id,
        'p_seat': seat,
      });
      if (rolled == null) {
        botRunning = false;
        return;
      }
      final d = rolled.dice ?? 1;
      await Future.delayed(const Duration(milliseconds: 500));
      final legal = LudoRules.legal(rolled.tokens[seat], d);
      if (legal.isEmpty) {
        await _call('ludo_push', {
          'p_game': rolled.id,
          'p_seat': seat,
          'p_tokens': rolled.tokens,
          'p_dice': d,
          'p_turn': (seat + 1) % 4,
          'p_winner': null,
          'p_log': _pushLog(
            rolled,
            '${LudoRules.nameOf(rolled, seat)} رمى $d ومفيش حركة',
          ),
        });
      } else {
        final tok = _botPick(rolled.tokens[seat], legal);
        final res = LudoRules.apply(rolled.tokens, seat, tok, d);
        final tokens = res[0] as List<List<int>>;
        final captured = res[1] as int;
        final finished = res[2] as int;
        final extra = d == 6 || captured > 0;
        final won = finished == 4 ? seat : null;
        var line = '${LudoRules.nameOf(rolled, seat)} رمى $d';
        if (captured > 0) line += ' وأكل $captured';
        if (won != null) line = '${LudoRules.nameOf(rolled, seat)} كسب اللعبة';
        await _call('ludo_push', {
          'p_game': rolled.id,
          'p_seat': seat,
          'p_tokens': tokens,
          'p_dice': extra ? null : d,
          'p_turn': won != null || extra ? seat : (seat + 1) % 4,
          'p_winner': won,
          'p_log': _pushLog(rolled, line),
        });
      }
    } finally {
      botRunning = false;
      if (mounted) _maybeBots();
    }
  }

  int _botPick(List<int> t, List<int> legal) {
    var best = legal.first;
    var bestScore = -1;
    for (final k in legal) {
      final r = t[k];
      var score = 0;
      if (r == -1) {
        score = 30;
      } else {
        final nr = r + 6;
        if (nr >= 51 && nr <= 56) score = 60;
        score += r ~/ 6;
      }
      if (score > bestScore) {
        bestScore = score;
        best = k;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final cur = g;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF2A1A0B),
        appBar: AppBar(
          backgroundColor: const Color(0xFF2A1A0B),
          title: const Text(
            'لودو أونلاين',
            style: TextStyle(color: gold, fontWeight: FontWeight.bold),
          ),
          iconTheme: const IconThemeData(color: gold),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6B4620), Color(0xFF4A2F13), Color(0xFF24170B)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: cur == null
                ? _home()
                : cur.status == 'lobby'
                ? _lobby(cur)
                : _play(cur),
          ),
        ),
      ),
    );
  }

  Widget _home() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: gold.withOpacity(.55)),
          ),
          child: Column(
            children: [
              const Text(
                'لودو أونلاين',
                style: TextStyle(
                  color: gold,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '٤ لاعبين على النت. الكراسي الفاضية بيكمّلها روبوت.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: const Color(0xFF24170B),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: busy ? null : _newGame,
                  child: const Text(
                    'اعمل لعبة جديدة',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'انضم بكود',
                style: TextStyle(
                  color: gold,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _codeCtl,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: Colors.white, letterSpacing: 4),
                decoration: InputDecoration(
                  hintText: 'ABC123',
                  hintStyle: const TextStyle(color: Colors.white30),
                  filled: true,
                  fillColor: const Color(0xFF1A1008),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: gold,
                    side: BorderSide(color: gold.withOpacity(.6)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: busy ? null : _joinByCode,
                  child: const Text('دخول'),
                ),
              ),
            ],
          ),
        ),
        if (err != null) ...[
          const SizedBox(height: 12),
          Text(
            err!,
            style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _lobby(LudoGame cur) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: gold.withOpacity(.5)),
          ),
          child: Row(
            children: [
              const Text(
                'كود اللعبة',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
              const SizedBox(width: 10),
              Text(
                cur.code,
                style: const TextStyle(
                  color: gold,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                ),
              ),
              const Spacer(),
              Text(
                '${cur.filled}/٤',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ludoCols[i].withOpacity(.35), card],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: ludoCols[i].withOpacity(.8)),
                ),
                child: i < cur.seats.length
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: ludoCols[i],
                            child: Text(
                              _initial(cur.seats[i].name),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cur.seats[i].name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                          if (cur.seats[i].bot)
                            const Text(
                              'روبوت',
                              style: TextStyle(
                                color: Colors.white38,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.event_seat_outlined,
                            color: Colors.white24,
                            size: 30,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'فاضي',
                            style: TextStyle(
                              color: Colors.white30,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: gold,
                  side: BorderSide(color: gold.withOpacity(.6)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: busy ? null : _fillBots,
                icon: const Icon(Icons.smart_toy_outlined, size: 18),
                label: const Text('روبوت'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: const Color(0xFF24170B),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: busy ? null : _start,
                child: const Text(
                  'ابدأ اللعب',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        if (err != null) ...[
          const SizedBox(height: 10),
          Text(
            err!,
            style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _play(LudoGame cur) {
    final myTurn = cur.playing && cur.turn == mySeat && mySeat >= 0;
    final d = cur.dice;
    final legal = (myTurn && d != null)
        ? LudoRules.legal(cur.tokens[mySeat], d)
        : <int>[];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: cur.turn == i ? gold : Colors.white12,
                        width: cur.turn == i ? 1.6 : 1,
                      ),
                      boxShadow: cur.turn == i
                          ? [
                              BoxShadow(
                                color: gold.withOpacity(.35),
                                blurRadius: 12,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: ludoCols[i],
                          child: Text(
                            i < cur.seats.length
                                ? _initial(cur.seats[i].name)
                                : '؟',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          i < cur.seats.length ? cur.seats[i].name : '—',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          '${cur.tokens[i].where((x) => x == 56).length}/٤',
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (c, box) {
                _lastBoardSide = box.maxWidth;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFF7E2A6),
                              Color(0xFFD9A845),
                              Color(0xFF8C5A1C),
                              Color(0xFFE7C173),
                              Color(0xFFA87429),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black54,
                              blurRadius: 22,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(7),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: GestureDetector(
                            onTapUp: (det) =>
                                _tapBoard(det.localPosition, legal),
                            child: CustomPaint(
                              painter: _LudoPainter(
                                tokens: cur.tokens,
                                activeSeat: cur.turn,
                                legal: legal,
                              ),
                              size: Size.infinite,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (var i = 0; i < 4; i++) _cornerAvatar(i, cur),
                  ],
                );
              },
            ),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    'سجل الحركات',
                    style: TextStyle(
                      color: gold,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: cur.log.isEmpty
                      ? const Center(
                          child: Text(
                            'لسه مفيش حركات',
                            style: TextStyle(
                              color: Colors.white24,
                              fontSize: 11,
                            ),
                          ),
                        )
                      : ListView(
                          reverse: true,
                          padding: EdgeInsets.zero,
                          children: [
                            for (final line in cur.log.reversed)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Text(
                                  '• $line',
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cur.done
                          ? '${cur.winner != null ? LudoRules.nameOf(cur, cur.winner!) : ''} كسب اللعبة'
                          : myTurn
                          ? (d == null
                                ? 'دورك · دوس على الزهر'
                                : 'دورك · اختار القطعة')
                          : 'دور ${LudoRules.nameOf(cur, cur.turn)}',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    if (cur.log.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          cur.log.last,
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (cur.done)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: const Color(0xFF24170B),
                  ),
                  onPressed: () => setState(() => g = null),
                  child: const Text('لعبة جديدة'),
                )
              else
                GestureDetector(
                  onTap: (myTurn && d == null && !busy) ? _roll : null,
                  child: _Die(value: d, enabled: myTurn && d == null),
                ),
            ],
          ),
        ),
      ],
    );
  }

  double _lastBoardSide = 0;

  Offset _tokenOffset(int seat, int tok, int r, double cell) {
    if (r < 0) {
      final s = ludoBaseSlots[seat][tok];
      return Offset(s[0] * cell, s[1] * cell);
    }
    if (r <= 50) {
      final c = ludoRing[(ludoStarts[seat] + r) % 52];
      return Offset(c[0] * cell + cell / 2, c[1] * cell + cell / 2);
    }
    if (r <= 55) {
      final c = ludoHomeCols[seat][r - 51];
      return Offset(c[0] * cell + cell / 2, c[1] * cell + cell / 2);
    }
    final dir = const [
      [-0.55, -0.55],
      [0.55, -0.55],
      [0.55, 0.55],
      [-0.55, 0.55],
    ][seat];
    final jitter = const [
      [-0.16, -0.16],
      [0.16, -0.16],
      [0.16, 0.16],
      [-0.16, 0.16],
    ][tok];
    return Offset(
      (7.5 + dir[0] + jitter[0]) * cell,
      (7.5 + dir[1] + jitter[1]) * cell,
    );
  }

  void _tapBoard(Offset p, List<int> legal) {
    final cur = g;
    if (cur == null || legal.isEmpty || mySeat < 0) return;
    final side = _lastBoardSide - 14;
    if (side <= 0) return;
    final cell = side / 15;
    var bestTok = -1;
    var bestD = 1e9;
    for (final k in legal) {
      final pos = _tokenOffset(mySeat, k, cur.tokens[mySeat][k], cell);
      final dd = (pos - p).distance;
      if (dd < bestD) {
        bestD = dd;
        bestTok = k;
      }
    }
    if (bestTok >= 0 && bestD < cell * 1.2) _move(bestTok);
  }

  Widget _cornerAvatar(int i, LudoGame cur) {
    final align = const [
      Alignment.topLeft,
      Alignment.topRight,
      Alignment.bottomRight,
      Alignment.bottomLeft,
    ][i];
    return Align(
      alignment: align,
      child: FractionallySizedBox(
        widthFactor: 0.18,
        heightFactor: 0.18,
        child: Container(
          margin: const EdgeInsets.all(1),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Color.lerp(ludoCols[i], Colors.white, .45)!,
                ludoCols[i],
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: CircleAvatar(
            backgroundColor: Color.lerp(ludoCols[i], Colors.black, .25),
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  i < cur.seats.length ? _initial(cur.seats[i].name) : '؟',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _initial(String n) {
    final t = n.trim();
    return t.isEmpty ? '؟' : t.substring(0, 1);
  }
}

class _Die extends StatelessWidget {
  final int? value;
  final bool enabled;
  const _Die({this.value, required this.enabled});

  @override
  Widget build(BuildContext context) {
    final v = value ?? 0;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 0.95,
          colors: [Color(0xFFFFFBEA), Color(0xFFF3D583), Color(0xFFC6922B)],
        ),
        boxShadow: [
          BoxShadow(
            color: enabled ? const Color(0xFF7E5716) : Colors.black45,
            offset: const Offset(0, 5),
            blurRadius: 2,
          ),
          const BoxShadow(
            color: Colors.black45,
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: v == 0
          ? const Center(
              child: Icon(Icons.casino, color: Color(0xFF6B4A22), size: 26),
            )
          : Padding(
              padding: const EdgeInsets.all(9),
              child: CustomPaint(painter: _Pips(v)),
            ),
    );
  }
}

class _Pips extends CustomPainter {
  final int v;
  _Pips(this.v);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF241305);
    final w = size.width;
    final h = size.height;
    final r = w * 0.11;
    const layout = {
      1: [
        [0.5, 0.5],
      ],
      2: [
        [0.27, 0.27],
        [0.73, 0.73],
      ],
      3: [
        [0.25, 0.25],
        [0.5, 0.5],
        [0.75, 0.75],
      ],
      4: [
        [0.27, 0.27],
        [0.73, 0.27],
        [0.27, 0.73],
        [0.73, 0.73],
      ],
      5: [
        [0.25, 0.25],
        [0.75, 0.25],
        [0.5, 0.5],
        [0.25, 0.75],
        [0.75, 0.75],
      ],
      6: [
        [0.27, 0.22],
        [0.73, 0.22],
        [0.27, 0.5],
        [0.73, 0.5],
        [0.27, 0.78],
        [0.73, 0.78],
      ],
    };
    for (final d in layout[v] ?? const <List<double>>[]) {
      canvas.drawCircle(Offset(d[0] * w, d[1] * h), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Pips old) => old.v != v;
}

class _LudoPainter extends CustomPainter {
  final List<List<int>> tokens;
  final int activeSeat;
  final List<int> legal;
  _LudoPainter({
    required this.tokens,
    required this.activeSeat,
    required this.legal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;
    final side = size.width;

    final fieldRect = Rect.fromLTWH(0, 0, side, side);
    canvas.drawRect(
      fieldRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.55),
          radius: 1.1,
          colors: [Color(0xFF2FA36B), Color(0xFF157A48), Color(0xFF0A4A2A)],
        ).createShader(fieldRect),
    );

    final pat = Paint()
      ..color = const Color(0x227FE0AC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final step = cell * 0.9;
    for (var i = -side; i < side * 2; i += step) {
      canvas.drawLine(Offset(i, 0), Offset(i + side, side), pat);
      canvas.drawLine(Offset(i, 0), Offset(i - side, side), pat);
    }

    final tile = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFDF2), Color(0xFFF4E7C8), Color(0xFFDCC79C)],
      ).createShader(Rect.fromLTWH(0, 0, side, side));
    final tileEdge = Paint()
      ..color = const Color(0xFFC9A87A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    void tileAt(int x, int y) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(x * cell + 0.6, y * cell + 0.6, cell - 1.2, cell - 1.2),
        Radius.circular(cell * 0.18),
      );
      canvas.drawRRect(r, tile);
      canvas.drawRRect(r, tileEdge);
    }

    for (var x = 0; x < 6; x++) {
      for (var y = 6; y < 9; y++) {
        tileAt(x, y);
      }
    }
    for (var x = 6; x < 9; x++) {
      for (var y = 0; y < 6; y++) {
        tileAt(x, y);
      }
    }
    for (var x = 9; x < 15; x++) {
      for (var y = 6; y < 9; y++) {
        tileAt(x, y);
      }
    }
    for (var x = 6; x < 9; x++) {
      for (var y = 9; y < 15; y++) {
        tileAt(x, y);
      }
    }

    for (var i = 0; i < 4; i++) {
      final px = ludoPads[i][0] * cell;
      final py = ludoPads[i][1] * cell;
      final pad = RRect.fromRectAndRadius(
        Rect.fromLTWH(px + 3, py + 3, 6 * cell - 6, 6 * cell - 6),
        Radius.circular(cell * 0.75),
      );
      canvas.drawRRect(
        pad,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 0.95,
            colors: [
              Color.lerp(ludoCols[i], Colors.white, .55)!,
              ludoCols[i],
              Color.lerp(ludoCols[i], Colors.black, .45)!,
            ],
          ).createShader(pad.outerRect),
      );
      final inner = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          px + cell * 0.7,
          py + cell * 0.7,
          6 * cell - cell * 1.4,
          6 * cell - cell * 1.4,
        ),
        Radius.circular(cell * 0.55),
      );
      canvas.drawRRect(inner, Paint()..color = const Color(0xFFFFFCF0));
      for (final slot in ludoBaseSlots[i]) {
        final c = Offset(slot[0] * cell, slot[1] * cell);
        canvas.drawCircle(
          c,
          cell * 0.44,
          Paint()..color = const Color(0xFFEFE3C6),
        );
        canvas.drawCircle(
          c.translate(0, -cell * 0.05),
          cell * 0.4,
          Paint()..color = const Color(0xFFFFFDF6),
        );
      }
    }

    for (var i = 0; i < 4; i++) {
      for (final c in ludoHomeCols[i]) {
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            c[0] * cell + 1.2,
            c[1] * cell + 1.2,
            cell - 2.4,
            cell - 2.4,
          ),
          Radius.circular(cell * 0.18),
        );
        canvas.drawRRect(
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.45),
              radius: 0.95,
              colors: [
                Color.lerp(ludoCols[i], Colors.white, .5)!,
                ludoCols[i],
                Color.lerp(ludoCols[i], Colors.black, .35)!,
              ],
            ).createShader(r.outerRect),
        );
      }
    }

    final cRect = Rect.fromLTWH(6 * cell, 6 * cell, 3 * cell, 3 * cell);
    canvas.drawRect(cRect, Paint()..color = const Color(0xFFFFFCF0));
    final mid = Offset(7.5 * cell, 7.5 * cell);
    final corners = [
      Offset(6 * cell, 6 * cell),
      Offset(9 * cell, 6 * cell),
      Offset(9 * cell, 9 * cell),
      Offset(6 * cell, 9 * cell),
    ];
    for (var i = 0; i < 4; i++) {
      final path = Path()
        ..moveTo(corners[i].dx, corners[i].dy)
        ..lineTo(corners[(i + 1) % 4].dx, corners[(i + 1) % 4].dy)
        ..lineTo(mid.dx, mid.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = ludoCols[i]);
    }

    for (var s = 0; s < 4; s++) {
      for (var k = 0; k < 4; k++) {
        final r = tokens[s][k];
        final pos = _tokenPos(s, k, r, cell);
        final isLegal = s == activeSeat && legal.contains(k);
        _pawn(canvas, pos, ludoCols[s], cell * 1.55, isLegal);
      }
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1, 1, side - 2, side - 2),
        Radius.circular(cell),
      ),
      Paint()
        ..color = const Color(0x2EFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  Offset _tokenPos(int seat, int tok, int r, double cell) {
    if (r < 0) {
      final s = ludoBaseSlots[seat][tok];
      return Offset(s[0] * cell, s[1] * cell);
    }
    if (r <= 50) {
      final c = ludoRing[(ludoStarts[seat] + r) % 52];
      return Offset(c[0] * cell + cell / 2, c[1] * cell + cell / 2);
    }
    if (r <= 55) {
      final c = ludoHomeCols[seat][r - 51];
      return Offset(c[0] * cell + cell / 2, c[1] * cell + cell / 2);
    }
    final dir = const [
      [-0.55, -0.55],
      [0.55, -0.55],
      [0.55, 0.55],
      [-0.55, 0.55],
    ][seat];
    final jitter = const [
      [-0.16, -0.16],
      [0.16, -0.16],
      [0.16, 0.16],
      [-0.16, 0.16],
    ][tok];
    return Offset(
      (7.5 + dir[0] + jitter[0]) * cell,
      (7.5 + dir[1] + jitter[1]) * cell,
    );
  }

  void _pawn(Canvas canvas, Offset p, Color col, double s, bool glow) {
    final light = Color.lerp(col, Colors.white, .55)!;
    final dark = Color.lerp(col, Colors.black, .45)!;
    if (glow) {
      canvas.drawCircle(
        p.translate(0, -s * 0.32),
        s * 0.56,
        Paint()
          ..color = const Color(0xFFFFD970)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.07,
      );
      canvas.drawCircle(
        p.translate(0, -s * 0.32),
        s * 0.62,
        Paint()..color = const Color(0x44FFE9A8),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: p.translate(0, s * 0.06),
        width: s * 0.9,
        height: s * 0.3,
      ),
      Paint()..color = const Color(0x55000000),
    );
    final baseRect = Rect.fromCenter(
      center: p,
      width: s * 0.86,
      height: s * 0.30,
    );
    canvas.drawOval(
      baseRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light, col, dark],
        ).createShader(baseRect),
    );
    final body = Path()
      ..moveTo(p.dx - s * 0.33, p.dy - s * 0.05)
      ..quadraticBezierTo(
        p.dx - s * 0.35,
        p.dy - s * 0.30,
        p.dx - s * 0.15,
        p.dy - s * 0.44,
      )
      ..lineTo(p.dx + s * 0.15, p.dy - s * 0.44)
      ..quadraticBezierTo(
        p.dx + s * 0.35,
        p.dy - s * 0.30,
        p.dx + s * 0.33,
        p.dy - s * 0.05,
      )
      ..close();
    final bodyRect = Rect.fromCenter(
      center: p.translate(0, -s * 0.2),
      width: s * 0.7,
      height: s * 0.45,
    );
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, col, dark],
        ).createShader(bodyRect),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: p.translate(0, -s * 0.45),
        width: s * 0.42,
        height: s * 0.16,
      ),
      Paint()..color = col,
    );
    final headC = p.translate(0, -s * 0.64);
    canvas.drawCircle(
      headC,
      s * 0.21,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.45),
          radius: 0.9,
          colors: [light, col, dark],
        ).createShader(Rect.fromCircle(center: headC, radius: s * 0.21)),
    );
    canvas.drawCircle(
      headC.translate(-s * 0.06, -s * 0.06),
      s * 0.055,
      Paint()..color = const Color(0xCCFFFFFF),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: p.translate(-s * 0.1, -s * 0.28),
        width: s * 0.08,
        height: s * 0.18,
      ),
      Paint()..color = const Color(0x55FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _LudoPainter old) =>
      old.tokens != tokens ||
      old.activeSeat != activeSeat ||
      old.legal != legal;
}

LudoGame _demoGame() {
  return LudoGame(
    id: 'demo',
    code: 'AB12CD',
    status: 'playing',
    seats: [
      LudoSeat(i: 0, uid: 'demo', name: 'محمد', avatar: '', bot: false),
      LudoSeat(i: 1, uid: 'u2', name: 'سارة', avatar: '', bot: false),
      LudoSeat(i: 2, name: 'روبوت ١', avatar: '', bot: true),
      LudoSeat(i: 3, name: 'روبوت ٢', avatar: '', bot: true),
    ],
    tokens: [
      [-1, -1, 3, 51],
      [-1, 12, -1, 44],
      [-1, 4, -1, 27],
      [2, -1, -1, -1],
    ],
    turn: 0,
    dice: 5,
    winner: null,
    log: ['سارة رمت ٣ وطلع لها قطعة جديدة', 'محمد أكل قطعة نور'],
  );
}
