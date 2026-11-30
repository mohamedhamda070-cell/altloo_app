import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart' show demo, gold;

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
      return;
    }
    setState(() => _cur = _q.removeAt(0));
    _c.forward(from: 0);
  }

  @override
  void dispose() {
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
    final w = MediaQuery.of(context).size.width;
    return Positioned(
      top: MediaQuery.of(context).padding.top + 4, left: 8, right: 8,
      child: IgnorePointer(
        child: Container(
          height: 34,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: lucky ? const [Color(0xFF8A1F0B), Color(0xFFFFB02E), Color(0xFF8A1F0B)] : const [Color(0xFF5A3606), Color(0xFFFFD36B), Color(0xFF5A3606)]),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: const Color(0xFFFFF0B0), width: 1.5),
            boxShadow: [BoxShadow(color: gold.withOpacity(.5), blurRadius: 12)],
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = _c.value;
              return Transform.translate(
                offset: Offset((w * 0.5) - (w + 420) * t, 0),
                child: OverflowBox(
                  maxWidth: double.infinity,
                  alignment: Alignment.center,
                  child: Text('${e['text']}', maxLines: 1, softWrap: false, textDirection: TextDirection.rtl,
                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 15, decoration: TextDecoration.none)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
