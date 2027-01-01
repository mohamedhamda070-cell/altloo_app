import 'package:flutter/material.dart';

import 'main.dart' show gold;
import 'ludo.dart';
import 'jacaro.dart';
import 'domino.dart';
import 'backgammon.dart';
import 'chess.dart';
import 'uno.dart';

const _goldHi = Color(0xFFFFE9A8);

/// The games sheet that opens from the room's game icon. Every game is a real
/// screen inside the app — nothing opens a browser and nothing leaves the room.
class GamesSheet extends StatelessWidget {
  final String? roomId;
  final String roomName;
  const GamesSheet({super.key, this.roomId, this.roomName = ''});

  static const _games = <List<String>>[
    ['ludo', 'لودو', '٤ لاعبين · أونلاين في الغرفة أو مع الروبوت'],
    ['uno', 'أونو', '٢ لـ ٤ لاعبين · مع الروبوت'],
    ['jacaro', 'جاكارو', '٤ لاعبين · مع الروبوت'],
    ['domino', 'دومينو', 'لاعبين · مع الروبوت'],
    ['backgammon', 'طاولة', 'لاعبين · مع الروبوت'],
    ['chess', 'شطرنج', 'لاعبين · مع الروبوت'],
  ];

  void _open(BuildContext ctx, String id) {
    Navigator.pop(ctx);
    Widget page;
    switch (id) {
      case 'ludo':
        page = LudoScreen(roomId: roomId);
      case 'uno':
        page = UnoScreen(roomId: roomId);
      case 'jacaro':
        page = JacaroScreen(roomId: roomId);
      case 'domino':
        page = DominoScreen(roomId: roomId);
      case 'backgammon':
        page = BackgammonScreen(roomId: roomId);
      case 'chess':
        page = ChessScreen(roomId: roomId);
      default:
        page = _ComingSoon(title: _games.firstWhere((g) => g[0] == id)[1]);
    }
    Navigator.push(ctx, MaterialPageRoute(builder: (_) => page));
  }

  IconData _icon(String id) => switch (id) {
        'ludo' => Icons.casino,
        'uno' => Icons.style,
        'jacaro' => Icons.apps,
        'domino' => Icons.view_week,
        'backgammon' => Icons.change_history,
        _ => Icons.grid_on,
      };

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF241708), Color(0xFF0C0805)]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: gold, width: 2)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 52, height: 5, decoration: BoxDecoration(color: gold.withOpacity(.55), borderRadius: BorderRadius.circular(3))),
          const SizedBox(height: 10),
          const Text('الألعاب', style: TextStyle(fontFamily: 'Cairo', fontSize: 19, fontWeight: FontWeight.w900, color: _goldHi)),
          const SizedBox(height: 2),
          const Text('اللعب جوه الغرفة — من غير متصفح ومفيش أي راهن',
              style: TextStyle(fontFamily: 'Cairo', fontSize: 11, color: Colors.white60)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.75,
            children: [
              for (final g in _games)
                GestureDetector(
                  onTap: () => _open(context, g[0]),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3A2610), Color(0xFF150E07)]),
                      border: Border.all(color: gold.withOpacity(.75), width: 1.4),
                      boxShadow: [BoxShadow(color: gold.withOpacity(.22), blurRadius: 12)],
                    ),
                    child: Row(children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF0B0703),
                          border: Border.all(color: gold.withOpacity(.55), width: 1),
                          boxShadow: [BoxShadow(color: gold.withOpacity(.45), blurRadius: 10)],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Image.asset('assets/gameicons/${g[0]}.png', fit: BoxFit.contain,
                              filterQuality: FilterQuality.high),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(g[1], style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w900, color: _goldHi)),
                          Text(g[2], maxLines: 2, style: const TextStyle(fontFamily: 'Cairo', fontSize: 9, color: Colors.white54, height: 1.3)),
                        ]),
                      ),
                    ]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(color: const Color(0xFF1B1208), borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(.35))),
            child: const Row(children: [
              Icon(Icons.card_giftcard, color: _goldHi, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text('مكافأة اللعب اليومية ٥٠٠ كوين — مرة واحدة في اليوم، ومفيش أي شراء أو راهن',
                    style: TextStyle(fontFamily: 'Cairo', fontSize: 10.5, color: Colors.white70, height: 1.35)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  final String title;
  const _ComingSoon({required this.title});
  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFF0B0906),
          appBar: AppBar(title: Text(title)),
          body: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.hourglass_bottom, color: _goldHi, size: 40),
              const SizedBox(height: 10),
              Text('$title جاية في نفس النسخة', style: const TextStyle(fontFamily: 'Cairo', color: _goldHi, fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      );
}

/// Opens the games sheet over the room.
Future<void> openGamesSheet(BuildContext context, {String? roomId, String roomName = ''}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => GamesSheet(roomId: roomId, roomName: roomName),
  );
}
