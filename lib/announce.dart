import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo, gold, card;

SupabaseClient get _c => Supabase.instance.client;

/// Two buttons on top of the messages tab: the official account and the notifications list.
class InboxHeader extends StatefulWidget {
  const InboxHeader({super.key});
  @override
  State<InboxHeader> createState() => _InboxHeaderState();
}

class _InboxHeaderState extends State<InboxHeader> {
  int official = 0, notice = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        official = 1;
        notice = 3;
      });
      return;
    }
    try {
      final r = await _c.rpc('announcement_unread') as Map;
      if (mounted) setState(() {
        official = (r['official'] as num).toInt();
        notice = (r['notice'] as num).toInt();
      });
    } catch (_) {}
  }

  Widget _btn(String kind, String label, IconData icon, int n) => Expanded(
        child: GestureDetector(
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementsScreen(kind: kind, title: label)));
            _load();
          },
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(.45))),
              child: Row(children: [
                Container(width: 38, height: 38, decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withOpacity(.18)), child: Icon(icon, color: gold)),
                const SizedBox(width: 10),
                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
              ]),
            ),
            if (n > 0)
              Positioned(
                top: -6,
                left: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(12)),
                  child: Text(n > 99 ? '+99' : '$n', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Row(children: [
          _btn('official', 'altloo الرسمي', Icons.verified, official),
          const SizedBox(width: 10),
          _btn('notice', 'الإشعارات', Icons.campaign, notice),
        ]),
      );
}

class AnnouncementsScreen extends StatefulWidget {
  final String kind, title;
  const AnnouncementsScreen({super.key, required this.kind, required this.title});
  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        items = [
          {'title': 'حفلة افتتاح altloo Eg 🎉', 'body': 'النهارده الساعة 9 مساءً في غرفة الافتتاح. هدايا وجوايز للكل!', 'created_at': DateTime.now().toIso8601String()},
        ];
      });
      return;
    }
    try {
      final r = await _c.rpc('list_announcements', params: {'p_kind': widget.kind}) as List;
      await _c.rpc('mark_announcements_read', params: {'p_kind': widget.kind});
      if (mounted) setState(() {
        items = r;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: Text(widget.title)),
          body: loading
              ? const Center(child: CircularProgressIndicator(color: gold))
              : items.isEmpty
                  ? const Center(child: Text('مفيش رسائل لسه', style: TextStyle(color: Colors.white70)))
                  : ListView(padding: const EdgeInsets.all(14), children: [
                      for (final a in items)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(.35))),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${a['title']}', style: const TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Text('${a['body']}', style: const TextStyle(height: 1.5)),
                            const SizedBox(height: 8),
                            Text(DateTime.parse('${a['created_at']}').toLocal().toString().substring(0, 16), style: const TextStyle(color: Colors.white38, fontSize: 12)),
                          ]),
                        ),
                    ]),
        ),
      );
}

/// Owner screen: write an announcement that reaches everyone without an app update.
class AnnounceAdminScreen extends StatefulWidget {
  const AnnounceAdminScreen({super.key});
  @override
  State<AnnounceAdminScreen> createState() => _AnnounceAdminScreenState();
}

class _AnnounceAdminScreenState extends State<AnnounceAdminScreen> {
  final title = TextEditingController();
  final body = TextEditingController();
  String kind = 'official';
  String msg = '';
  bool busy = false;

  Future<void> _send() async {
    if (title.text.trim().isEmpty || body.text.trim().isEmpty) {
      setState(() => msg = 'اكتب العنوان والرسالة');
      return;
    }
    if (demo) return;
    setState(() => busy = true);
    try {
      await _c.rpc('admin_post_announcement', params: {'p_kind': kind, 'p_title': title.text, 'p_body': body.text});
      title.clear();
      body.clear();
      msg = 'اتبعتت ✅ وصلت لكل المستخدمين';
    } catch (_) {
      msg = 'حصل خطأ';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: const Text('إرسال إعلان للكل')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            const Text('الرسالة بتظهر عند كل المستخدمين من غير تحديث، مع رقم أحمر على الأيقونة.', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'official', label: Text('altloo الرسمي')), ButtonSegment(value: 'notice', label: Text('الإشعارات'))],
              selected: {kind},
              onSelectionChanged: (s) => setState(() => kind = s.first),
            ),
            TextField(controller: title, maxLength: 80, decoration: const InputDecoration(labelText: 'العنوان')),
            TextField(controller: body, maxLength: 1000, maxLines: 5, decoration: const InputDecoration(labelText: 'الرسالة')),
            const SizedBox(height: 10),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: busy ? null : _send,
              child: Text(busy ? '...' : 'إرسال للكل', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(msg, style: const TextStyle(color: gold))),
          ]),
        ),
      );
}
