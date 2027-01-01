// rebuild: ensure the three card art backgrounds are included
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:convert';
import 'goldtheme.dart';
import 'rankbg_room.dart';
import 'rankbg_charm.dart';
import 'rankbg_wealth.dart';
import 'main.dart' show demo, gold, card;
import 'vipframe.dart';
import 'rankframe.dart';

SupabaseClient get _c => Supabase.instance.client;

const _titles = {'room': 'الغرفة', 'charm': 'الجاذبية', 'wealth': 'الثروة', 'support': 'داعمو الغرفة'};
const _cols = {
  'room': [Color(0xFF6B1B1B), Color(0xFF2A0B0B)],
  'charm': [Color(0xFF3B2A63), Color(0xFF160F2A)],
  'wealth': [Color(0xFF6B4A12), Color(0xFF241707)],
  'support': [Color(0xFF6B4A12), Color(0xFF241707)],
};

String _short(num n) => n >= 1000000 ? '${(n / 1000000).toStringAsFixed(1)}M' : n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';

Future<Map> _fetch(String kind, String period, {String? room}) async {
  if (demo) {
    final names = ['نور', 'أحمد', 'سارة', 'كريم', 'هدى', 'علي'];
    return {
      'ends_at': DateTime.now().add(const Duration(hours: 4, minutes: 18)).toIso8601String(),
      'rows': [for (var i = 0; i < 6; i++) {'id': 10001 + i, 'name': kind == 'room' ? 'غرفة ${names[i]}' : names[i], 'vip': 3 - i % 3, 'value': 2200000 - i * 310000, 'img': 'assets/rankframes/a1.jpg'}],
    };
  }
  final r = await _c.rpc('get_ranking', params: {'p_kind': kind, 'p_period': period, 'p_room': room});
  return Map.from(r as Map);
}

/// Three gold-framed cards under the home banner, each with the current top 3.
class RankingCards extends StatefulWidget {
  const RankingCards({super.key});
  @override
  State<RankingCards> createState() => _RankingCardsState();
}

class _RankingCardsState extends State<RankingCards> {
  final Map<String, List> tops = {};

  @override
  void initState() {
    super.initState();
    for (final k in const ['room', 'charm', 'wealth']) {
      _fetch(k, 'weekly').then((m) {
        if (mounted) setState(() => tops[k] = (m['rows'] as List).take(3).toList());
      }).catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        for (final k in const ['room', 'charm', 'wealth'])
          Expanded(
            child: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RankingPanel(kind: k))),
              child: Container(
                height: 96,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.all(2.6),
                decoration: BoxDecoration(
                  gradient: G.metalGrad,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(.9), blurRadius: 18, offset: const Offset(0, 8)),
                    BoxShadow(color: G.goldBright.withOpacity(.28), blurRadius: 14, spreadRadius: 1),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(children: [
                    Positioned.fill(child: Image.memory(base64Decode(k == 'room' ? kBg_room : (k == 'charm' ? kBg_charm : kBg_wealth)), fit: BoxFit.cover, gaplessPlayback: true)),
                    Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withOpacity(.55), Colors.black.withOpacity(.25), Colors.black.withOpacity(.65)])))),
                    Positioned.fill(child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white.withOpacity(.18), Colors.transparent, Colors.black.withOpacity(.30)], stops: const [0, .45, 1]))))),
                    Column(children: [
                  const SizedBox(height: 6),
                  Text(_titles[k]!, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    for (final i in const [1, 0, 2]) _mini((tops[k] != null && tops[k]!.length > i) ? tops[k]![i] : null, i == 0 ? 34.0 : 27.0),
                  ]),
                  const SizedBox(height: 6),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _mini(dynamic r, double s) => Container(
        width: s,
        height: s,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 1.5), color: Colors.black26),
        child: ClipOval(
          child: r != null && r['img'] != null
              ? Image.network('${r['img']}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => _ini(r, s))
              : r != null ? _ini(r, s) : Icon(Icons.person_outline, size: s * .6, color: Colors.white38),
        ),
      );
  Widget _ini(dynamic r, double s) => Center(child: Text('${r['name']}'.isEmpty ? '?' : '${r['name']}'.characters.first, style: TextStyle(color: gold, fontSize: s * .45, fontWeight: FontWeight.bold)));
}

/// Full ranking panel: daily/weekly toggle, reset countdown, podium of 3 and the list below.
class RankingPanel extends StatefulWidget {
  final String kind;
  final String? roomId;
  const RankingPanel({super.key, required this.kind, this.roomId});
  @override
  State<RankingPanel> createState() => _RankingPanelState();
}

class _RankingPanelState extends State<RankingPanel> {
  String period = 'daily';
  List rows = [];
  DateTime? ends;
  bool loading = true;
  Timer? t;
  Duration left = Duration.zero;

  @override
  void initState() {
    super.initState();
    _load();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (ends != null && mounted) setState(() => left = ends!.difference(DateTime.now()).isNegative ? Duration.zero : ends!.difference(DateTime.now()));
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final m = await _fetch(widget.kind, period, room: widget.roomId);
      if (!mounted) return;
      setState(() {
        rows = m['rows'] as List;
        ends = DateTime.parse('${m['ends_at']}').toLocal();
        left = ends!.difference(DateTime.now());
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  String _cd() {
    final d = left.isNegative ? Duration.zero : left;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.inDays > 0 ? '${d.inDays}ي ' : ''}${two(d.inHours % 24)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  Widget _pod(int i, double w, double h, Color c) {
    final r = i < rows.length ? rows[i] : null;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c, Colors.black87]),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26), bottom: Radius.circular(10)),
        border: Border.all(color: gold, width: 2.4),
        boxShadow: [BoxShadow(color: gold.withOpacity(.3), blurRadius: 14)],
      ),
      child: r == null
          ? const Center(child: Text('—', style: TextStyle(color: Colors.white38, fontSize: 24)))
          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${i + 1}', style: const TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.w900)),
              widget.kind == 'room'
                  ? ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: w * .55, height: w * .55, child: r['img'] != null ? Image.network('${r['img']}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: card)) : Container(color: card)))
                  : VipAvatar(name: '${r['name']}', url: r['img'] as String?, level: ((r['vip'] ?? 0) as num).toInt(), size: w * .55),
              const SizedBox(height: 4),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text('${r['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.monetization_on, color: gold, size: 15),
                const SizedBox(width: 3),
                Text(_short(r['value'] as num), style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
              ]),
            ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final col = _cols[widget.kind]![0];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(_titles[widget.kind]!)),
        body: Container(
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [col.withOpacity(.55), const Color(0xFF150D07)])),
          child: ListView(padding: const EdgeInsets.all(14), children: [
            Container(
              height: 44,
              decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(24), border: Border.all(color: gold.withOpacity(.6))),
              child: Row(children: [
                for (final p in const [['daily', 'يومي'], ['weekly', 'أسبوعي']])
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        period = p[0];
                        _load();
                      },
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: period == p[0] ? gold : Colors.transparent, borderRadius: BorderRadius.circular(20)),
                        child: Text(p[1], style: TextStyle(color: period == p[0] ? Colors.black : Colors.white70, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            Center(child: Text('بيتصفّر خلال ${_cd()}', style: const TextStyle(color: gold, fontSize: 15, fontWeight: FontWeight.bold))),
            const SizedBox(height: 18),
            if (loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: gold)))
            else if (rows.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('لسه مفيش ترتيب الفترة دي', style: TextStyle(color: Colors.white70))))
            else ...[
              Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (rows.length > 1)
                  RankFrame(rank: 2, name: '${rows[1]['name']}', avatarUrl: rows[1]['img'] as String?, width: 96, value: _short(rows[1]['value'] as num)),
                const SizedBox(width: 4),
                if (rows.isNotEmpty)
                  RankFrame(rank: 1, name: '${rows[0]['name']}', avatarUrl: rows[0]['img'] as String?, width: 122, value: _short(rows[0]['value'] as num)),
                const SizedBox(width: 4),
                if (rows.length > 2)
                  RankFrame(rank: 3, name: '${rows[2]['name']}', avatarUrl: rows[2]['img'] as String?, width: 96, value: _short(rows[2]['value'] as num)),
              ]),
              const SizedBox(height: 16),
              for (var i = 3; i < rows.length; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12), border: Border.all(color: gold.withOpacity(.35))),
                  child: Row(children: [
                    SizedBox(width: 30, child: Text('${i + 1}', style: const TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.bold))),
                    widget.kind == 'room'
                        ? ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 44, height: 44, child: rows[i]['img'] != null ? Image.network('${rows[i]['img']}', fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: card)) : Container(color: card)))
                        : VipAvatar(name: '${rows[i]['name']}', url: rows[i]['img'] as String?, level: ((rows[i]['vip'] ?? 0) as num).toInt(), size: 44),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${rows[i]['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold))),
                    const Icon(Icons.monetization_on, color: gold, size: 16),
                    const SizedBox(width: 4),
                    Text(_short(rows[i]['value'] as num), style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
                  ]),
                ),
            ],
          ]),
        ),
      ),
    );
  }
}
