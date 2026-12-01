import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'announce.dart';
import 'main.dart' show demo, gold, card;
import 'vipframe.dart';

SupabaseClient get _c => Supabase.instance.client;
Widget _rtl(Widget w) => Directionality(textDirection: TextDirection.rtl, child: w);

/// Messages tab: list of conversations, newest first, plus "message by ID".
class MessagesTab extends StatefulWidget {
  const MessagesTab({super.key});
  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab> {
  List<Map> convs = [];
  bool loading = true;
  Timer? t;

  @override
  void initState() {
    super.initState();
    _load();
    t = Timer.periodic(const Duration(seconds: 6), (_) => _load());
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        convs = [
          {'pid': 10015, 'name': 'أحمد', 'vip': 2, 'text': 'أهلاً يا محمد', 'unread': 2},
          {'pid': 10021, 'name': 'سارة', 'vip': 3, 'text': 'تمام شكراً', 'unread': 0},
        ];
      });
      return;
    }
    try {
      final me = _c.auth.currentUser!.id;
      final rows = await _c.from('dms').select().order('id', ascending: false).limit(200);
      final last = <String, Map>{};
      final unread = <String, int>{};
      for (final r in rows) {
        final peer = r['from_id'] == me ? r['to_id'] as String : r['from_id'] as String;
        last.putIfAbsent(peer, () => Map.from(r));
        if (r['to_id'] == me && r['read'] != true) unread[peer] = (unread[peer] ?? 0) + 1;
      }
      List<Map> out = [];
      if (last.isNotEmpty) {
        final ps = await _c.from('profiles').select('id,public_id,display_name,vip_level,avatar_url').inFilter('id', last.keys.toList());
        for (final p in ps) {
          out.add({'pid': p['public_id'], 'name': p['display_name'], 'vip': p['vip_level'], 'avatar': p['avatar_url'], 'text': last[p['id']]!['text'], 'unread': unread[p['id']] ?? 0, 'id': last[p['id']]!['id']});
        }
        out.sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
      }
      if (mounted) setState(() {
        convs = out;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _byId() async {
    final ctl = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (_) => _rtl(AlertDialog(
        title: const Text('رسالة لواحد برقم الـ ID'),
        content: TextField(controller: ctl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'مثال: 10015')),
        actions: [TextButton(onPressed: () => Navigator.pop(context, ctl.text.trim()), child: const Text('فتح'))],
      )),
    );
    final id = int.tryParse(v ?? '');
    if (id == null || !mounted) return;
    openDm(context, id, 'ID $id');
  }

  @override
  Widget build(BuildContext context) {
    return _rtl(Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(backgroundColor: gold, foregroundColor: Colors.black, onPressed: _byId, child: const Icon(Icons.edit)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(children: [
                  const InboxHeader(),
                  if (convs.isEmpty) const Padding(padding: EdgeInsets.all(40), child: Center(child: Text('مفيش رسائل لسه. اضغط على القلم عشان تبعت لواحد.', style: TextStyle(color: Colors.white70)))),
                  for (final c in convs)
                    ListTile(
                      leading: VipAvatar(name: '${c['name']}', url: c['avatar'] as String?, level: ((c['vip'] ?? 0) as num).toInt(), size: 52),
                      title: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${c['text']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: (c['unread'] as int) > 0
                          ? CircleAvatar(radius: 11, backgroundColor: Colors.red, child: Text('${c['unread']}', style: const TextStyle(fontSize: 12, color: Colors.white)))
                          : null,
                      onTap: () async {
                        await openDm(context, (c['pid'] as num).toInt(), '${c['name']}');
                        _load();
                      },
                    ),
                ]),
    ));
  }
}

Future<void> openDm(BuildContext context, int publicId, String name) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => DmScreen(publicId: publicId, name: name)));

class DmScreen extends StatefulWidget {
  final int publicId;
  final String name;
  const DmScreen({super.key, required this.publicId, required this.name});
  @override
  State<DmScreen> createState() => _DmScreenState();
}

class _DmScreenState extends State<DmScreen> {
  String? peer;
  String title = '';
  List<Map> msgs = [];
  final ctl = TextEditingController();
  Timer? t;
  String err = '';

  @override
  void initState() {
    super.initState();
    title = widget.name;
    if (demo) {
      msgs = [
        {'mine': false, 'text': 'أهلاً يا محمد'},
        {'mine': true, 'text': 'أهلاً بيك، عامل إيه؟'},
        {'mine': false, 'text': 'تمام الحمد لله 🌹'},
      ];
      return;
    }
    _init();
  }

  Future<void> _init() async {
    try {
      final p = await _c.from('profiles').select('id,display_name').eq('public_id', widget.publicId).maybeSingle();
      if (p == null) {
        setState(() => err = 'مفيش مستخدم بالـ ID ده');
        return;
      }
      peer = p['id'];
      setState(() => title = p['display_name']);
      await _load();
      t = Timer.periodic(const Duration(seconds: 3), (_) => _load());
    } catch (_) {
      setState(() => err = 'حصل خطأ');
    }
  }

  Future<void> _load() async {
    final me = _c.auth.currentUser!.id;
    try {
      final rows = await _c.from('dms').select().or('and(from_id.eq.$me,to_id.eq.$peer),and(from_id.eq.$peer,to_id.eq.$me)').order('id', ascending: false).limit(100);
      if (!mounted) return;
      setState(() => msgs = [for (final r in rows) {'mine': r['from_id'] == me, 'text': r['text']}]);
      await _c.rpc('mark_dm_read', params: {'p_peer': peer});
    } catch (_) {}
  }

  Future<void> _send() async {
    final v = ctl.text.trim();
    if (v.isEmpty) return;
    ctl.clear();
    if (demo) {
      setState(() => msgs.insert(0, {'mine': true, 'text': v}));
      return;
    }
    try {
      await _c.rpc('send_dm', params: {'p_to': widget.publicId, 'p_text': v});
      await _load();
    } catch (_) {
      setState(() => err = 'مقدرناش نبعت الرسالة');
    }
  }

  @override
  void dispose() {
    t?.cancel();
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _rtl(Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(children: [
        if (err.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(err, style: const TextStyle(color: Colors.redAccent))),
        Expanded(
          child: ListView(reverse: true, padding: const EdgeInsets.all(12), children: [
            for (final m in msgs)
              Align(
                alignment: m['mine'] ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  constraints: const BoxConstraints(maxWidth: 280),
                  decoration: BoxDecoration(color: m['mine'] ? const Color(0xFF6B4A12) : card, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(.3))),
                  child: Text('${m['text']}'),
                ),
              ),
          ]),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
            child: TextField(
              controller: ctl,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'اكتب رسالة...',
                filled: true,
                fillColor: card,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                suffixIcon: IconButton(onPressed: _send, icon: const Icon(Icons.send, color: gold)),
              ),
            ),
          ),
        ),
      ]),
    ));
  }
}
