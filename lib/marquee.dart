import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart' show demo, gold;

/// Set from the room tools sheet: hide prizes from other rooms.
bool hidePrizes = false;

/// True while a marquee entry is on screen, so the app shell can reserve
/// space for it instead of letting it overlap page headers.
final ValueNotifier<bool> marqueeOn = ValueNotifier<bool>(false);

/// Scrolling gold bar at the top of the whole app. Shown to everyone when
/// someone sends a custom gift, a very large gift, or wins the top lucky tier.
class MarqueeBar extends StatefulWidget {
  const MarqueeBar({super.key});
  @override
  State<MarqueeBar> createState() => _MarqueeBarState();
}

class _MarqueeBarState extends State<MarqueeBar> with SingleTickerProviderStateMixin {
  final List<Map> _q = [];
  Map? _cur;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9));
  RealtimeChannel? _ch;
  StreamSubscription? _auth;
  final Set<int> _seen = {};

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _next();
    });
    if (demo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _push({'id': 1, 'kind': 'custom', 'text': '🎬 أحمد أرسل هدية "التنين الذهبي" إلى سارة'});
      });
      return;
    }
    _listen();
    _auth = Supabase.instance.client.auth.onAuthStateChange.listen((_) => _listen());
  }

  void _listen() {
    final c = Supabase.instance.client;
    if (c.auth.currentSession == null) {
      _ch?.unsubscribe();
      _ch = null;
      return;
    }
    if (_ch != null) return;
    _ch = c
        .channel('marquee-global')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'marquee',
          callback: (p) => _push(Map.from(p.newRecord)),
        )
        .subscribe();
  }

  void _push(Map e) {
    if (hidePrizes) return;
    final id = (e['id'] as num?)?.toInt() ?? -1;
    if (_seen.contains(id)) return;
    _seen.add(id);
    if (_q.length > 6) _q.removeAt(0);
    _q.add(e);
    if (_cur == null) _next();
  }

  void _next() {
    if (!mounted) return;
    if (_q.isEmpty) {
      setState(() => _cur = null);
      marqueeOn.value = false;
      return;
    }
    setState(() => _cur = _q.removeAt(0));
    marqueeOn.value = true;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    marqueeOn.value = false;
    _auth?.cancel();
    _ch?.unsubscribe();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = _cur;
    if (e == null) return const SizedBox.shrink();
    final lucky = e['kind'] == 'lucky';
    final custom = e['kind'] == 'custom';
    final w = MediaQuery.of(context).size.width;
    final text = '${e['text']}';
    final m = RegExp(r'x(\d+)').firstMatch(text);
    final medal = lucky ? '${m?.group(1) ?? '10'}x' : custom ? '🎬' : '👑';
    const g1 = Color(0xFF6B3F05), g2 = Color(0xFFFFD36B), g3 = Color(0xFFFFF3B8);
    return Positioned(
      top: MediaQuery.of(context).padding.top + 2, left: 6, right: 6,
      child: IgnorePointer(
        child: SizedBox(
          height: 62,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            Container(
              height: 40,
              margin: const EdgeInsets.only(top: 8),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: lucky ? const [Color(0xFF7A1208), Color(0xFFFFB02E), Color(0xFF7A1208)] : const [g1, g2, g1]),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: g3, width: 2),
                boxShadow: [BoxShadow(color: gold.withOpacity(.65), blurRadius: 16, spreadRadius: 1)],
              ),
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white54, width: .8)),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) {
                    final t = _c.value;
                    return Transform.translate(
                      offset: Offset((w * 0.45) - (w + 420) * t, 0),
                      child: OverflowBox(
                        maxWidth: double.infinity,
                        alignment: Alignment.center,
                        child: Text(text, maxLines: 1, softWrap: false, textDirection: TextDirection.rtl,
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 16, decoration: TextDecoration.none)),
                      ),
                    );
                  },
                ),
              ),
            ),
            const Positioned(top: -2, child: Text('👑', style: TextStyle(fontSize: 22, decoration: TextDecoration.none))),
            Positioned(
              right: 4, top: 3,
              child: Container(
                width: 52, height: 52, alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Color(0xFF2A1604), Color(0xFF0B0602)]),
                  border: Border.all(color: g3, width: 2.5),
                  boxShadow: [BoxShadow(color: gold.withOpacity(.8), blurRadius: 10)],
                ),
                child: Text(medal, style: TextStyle(color: g2, fontSize: lucky ? 20 : 24, fontWeight: FontWeight.w900, decoration: TextDecoration.none)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
