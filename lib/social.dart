import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dm.dart';
import 'room.dart' show RoomScreen;
import 'gifts.dart' show giftEmoji;
import 'badges.dart';
import 'userbadges.dart';
import 'main.dart' show demo, gold, card, bg, buildTag;
import 'room.dart' show rankName, rankColor;
import 'vipframe.dart';

SupabaseClient get _c => Supabase.instance.client;
Widget _rtl(Widget w) => Directionality(textDirection: TextDirection.rtl, child: w);

void openProfile(BuildContext context, int publicId) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(publicId: publicId)));

class ProfileScreen extends StatefulWidget {
  final int publicId;
  const ProfileScreen({super.key, required this.publicId});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map? p;
  bool loading = true;
  bool mine = false;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    Badges.load().then((_) { if (mounted) setState(() {}); });
    UserBadges.load().then((_) { if (mounted) setState(() {}); });
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        loading = false;
        p = {
          'name': 'محمد', 'public_id': widget.publicId, 'vip': 3, 'followers': 12, 'following': 7, 'i_follow': false, 'gifts_in': 54000,
          'wall': [
            {'name': 'وردة', 'icon': 'rose', 'qty': 12},
            {'name': 'تاج', 'icon': 'crown', 'qty': 4},
            {'name': 'قلب', 'icon': 'heart', 'qty': 3},
            {'name': 'سيارة', 'icon': 'car', 'qty': 2},
            {'name': 'أسد', 'icon': 'lion', 'qty': 1},
          ]
        };
      });
      return;
    }
    try {
      final r = await _c.rpc('profile_card', params: {'p_public': widget.publicId});
      final me = await _c.from('profiles').select('public_id').eq('id', _c.auth.currentUser!.id).single();
      try {
        final cv = await _c.from('profiles').select('cover_url').eq('public_id', widget.publicId).maybeSingle();
        cover = cv?['cover_url'] as String?;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        p = r == null ? null : Map.from(r);
        mine = me['public_id'] == widget.publicId;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  String? cover;

  Future<void> _pickCover() async {
    if (demo) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (x == null) return;
    try {
      final bytes = await x.readAsBytes();
      if (bytes.length > 6 * 1024 * 1024) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الصورة كبيرة (أكتر من 6 ميجا)')));
        return;
      }
      final path = '${_c.auth.currentUser!.id}/cover_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _c.storage.from('avatars').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
      final url = _c.storage.from('avatars').getPublicUrl(path);
      await _c.rpc('set_my_cover', params: {'p_url': url});
      if (mounted) setState(() => cover = url);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مقدرناش نرفع الغلاف')));
    }
  }

  Future<void> _follow() async {
    if (p == null || busy) return;
    setState(() => busy = true);
    try {
      final on = p!['i_follow'] != true;
      if (!demo) await _c.rpc('follow_user', params: {'p_public': widget.publicId, 'p_on': on});
      setState(() {
        p!['i_follow'] = on;
        p!['followers'] = ((p!['followers'] as num).toInt() + (on ? 1 : -1));
      });
    } catch (_) {}
    if (mounted) setState(() => busy = false);
  }

  Widget _stat(String n, String l) => Expanded(
        child: Column(children: [
          Text(n, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: gold)),
          Text(l, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final lv = ((p?['vip'] ?? 0) as num).toInt();
    return _rtl(Scaffold(
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : p == null
              ? const Center(child: Text('مش لاقيين الحساب'))
              : ListView(padding: EdgeInsets.zero, children: [
                  Stack(clipBehavior: Clip.none, children: [
                    Container(
                      height: 210,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7A5314), Color(0xFF2A1A0A), bg]),
                        image: (cover != null && cover!.isNotEmpty) ? DecorationImage(image: NetworkImage(cover!), fit: BoxFit.cover, colorFilter: ColorFilter.mode(Colors.black.withOpacity(.25), BlendMode.darken)) : null,
                      ),
                    ),
                    if (mine)
                      Positioned(
                        left: 10,
                        top: 40,
                        child: GestureDetector(
                          onTap: _pickCover,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold)),
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.photo_camera, color: gold, size: 16), SizedBox(width: 4), Text('غلاف', style: TextStyle(color: gold, fontSize: 12))]),
                          ),
                        ),
                      ),
                    SafeArea(child: IconButton(icon: const Icon(Icons.arrow_forward, color: gold), onPressed: () => Navigator.pop(context))),
                    Positioned(
                      bottom: -40,
                      right: 0,
                      left: 0,
                      child: Center(child: VipAvatar(name: '${p!['name']}', url: p!['avatar'] as String?, level: lv, size: 140)),
                    ),
                  ]),
                  const SizedBox(height: 56),
                  Center(child: Row(mainAxisSize: MainAxisSize.min, children: [Text('${p!['name']}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), RoleBadge(widget.publicId, size: 12, skipLegend: true)])),
                  const SizedBox(height: 8),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: BadgeChips(widget.publicId, size: 11)),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IdChip((p!['public_id'] as num).toInt(), vip: ((p!['vip'] ?? 0) as num).toInt()),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: rankColor(lv).withOpacity(.2), borderRadius: BorderRadius.circular(12), border: Border.all(color: rankColor(lv))),
                      child: Text(lv > 0 ? 'VIP$lv · ${rankName(lv)}' : rankName(lv), style: TextStyle(color: rankColor(lv), fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withOpacity(.3))),
                    child: Row(children: [
                      _stat('${p!['followers']}', 'متابعين'),
                      _stat('${p!['following']}', 'بيتابع'),
                      _stat('${((p!['gifts_in'] ?? 0) as num).toInt()}', 'هدايا (كوين)'),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18),
                    child: Text('🎁 جدار الهدايا', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 10),
                  _wall(),
                  const SizedBox(height: 90),
                ]),
      bottomNavigationBar: p == null || mine
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: p!['i_follow'] == true ? Colors.white12 : gold, foregroundColor: p!['i_follow'] == true ? Colors.white : Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: _follow,
                      icon: Icon(p!['i_follow'] == true ? Icons.check : Icons.person_add),
                      label: Text(p!['i_follow'] == true ? 'بتتابعه' : 'تابع'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: () => openDm(context, widget.publicId, '${p!['name']}'),
                      icon: const Icon(Icons.chat),
                      label: const Text('دردشة'),
                    ),
                  ),
                ]),
              ),
            ),
    ));
  }

  Widget _wall() {
    final wall = [...((p!['wall'] ?? []) as List)];
    wall.sort((a, b) => ((b['qty'] ?? 0) as num).compareTo((a['qty'] ?? 0) as num));
    if (wall.isEmpty) {
      return const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لسه مفيش هدايا', style: TextStyle(color: Colors.white54))));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.82,
        children: [
          for (final g in wall)
            Stack(children: [
              Container(
                decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(.25))),
                padding: const EdgeInsets.all(6),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(giftEmoji('${g['icon']}'), style: const TextStyle(fontSize: 34)),
                  const SizedBox(height: 4),
                  Text('${g['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                ]),
              ),
              Positioned(
                top: 2,
                left: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(8)),
                  child: Text('x${g['qty']}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ]),
        ],
      ),
    );
  }
}

/// Bell with unread count for follow / room notifications.
class NotifBell extends StatefulWidget {
  const NotifBell({super.key});
  @override
  State<NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<NotifBell> {
  int unread = 0;
  Timer? t;
  @override
  void initState() {
    super.initState();
    _load();
    t = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() => unread = 2);
      return;
    }
    try {
      final r = await _c.from('notifications').select('id').eq('read', false).limit(99);
      if (mounted) setState(() => unread = r.length);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
        _load();
      },
      icon: Stack(clipBehavior: Clip.none, children: [
        const Icon(Icons.notifications_none, color: gold),
        if (unread > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
              child: Text('$unread', style: const TextStyle(fontSize: 9, color: Colors.white)),
            ),
          ),
      ]),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map> items = [];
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
          {'text': 'أحمد تابعك', 'read': false, 'kind': 'follow'},
          {'text': 'سارة فتح غرفة "سهرة الشلة" الآن', 'read': false, 'kind': 'room'},
        ];
      });
      return;
    }
    try {
      final r = await _c.from('notifications').select().order('id', ascending: false).limit(60);
      if (!mounted) return;
      setState(() {
        items = [for (final x in r) Map.from(x)];
        loading = false;
      });
      await _c.rpc('mark_notifs_read');
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _rtl(Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? const Center(child: Text('مفيش إشعارات', style: TextStyle(color: Colors.white54)))
              : ListView(children: [
                  for (final n in items)
                    ListTile(
                      tileColor: n['read'] == true ? null : gold.withOpacity(.08),
                      leading: Icon(n['kind'] == 'room' ? Icons.mic : n['kind'] == 'dm' ? Icons.chat_bubble : Icons.person_add, color: gold),
                      title: Text('${n['text']}'),
                      onTap: () {
                        final pl = n['payload'];
                        if (n['kind'] == 'follow' && pl is Map && pl['from'] != null) openProfile(context, (pl['from'] as num).toInt());
                        if (n['kind'] == 'dm' && pl is Map && pl['from'] != null) {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => DmScreen(publicId: (pl['from'] as num).toInt(), name: 'رسالة')));
                        }
                        if (n['kind'] == 'room' && pl is Map && pl['room'] != null && !demo) {
                          () async {
                            try {
                              final r = await _c.from('rooms').select('id,name,seats').eq('id', pl['room']).eq('active', true).maybeSingle();
                              if (r != null && context.mounted) {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => RoomScreen(roomId: r['id'], name: r['name'], seats: (r['seats'] as num).toInt())));
                              }
                            } catch (_) {}
                          }();
                        }
                      },
                    ),
                ]),
    ));
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _row(String t, {String? v, VoidCallback? onTap, Color? color}) => ListTile(
        title: Text(t, style: TextStyle(color: color)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (v != null) Text(v, style: const TextStyle(color: gold)),
          const Icon(Icons.chevron_left, color: Colors.white54),
        ]),
        onTap: onTap,
      );

  void _info(BuildContext context, String t, String body) => showDialog(
        context: context,
        builder: (_) => _rtl(AlertDialog(title: Text(t), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('تمام'))])),
      );

  @override
  Widget build(BuildContext context) {
    return _rtl(Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withOpacity(.3))),
          child: Column(children: [
            _row('اللغة', v: 'العربية'),
            _row('المستخدمون المحظورون', onTap: () => _info(context, 'المحظورون', 'الحظر بيتعمل من إدارة التطبيق. لو عايز تبلّغ عن حد، كلم خدمة العملاء.')),
            _row('خدمة العملاء', onTap: () => _info(context, 'خدمة العملاء', 'لو محتاج مساعدة، ابعت طلب من شاشة الشحن أو كلم الإدارة جوه التطبيق وهنتواصل معاك.')),
            _row('حذف حسابي', color: Colors.redAccent, onTap: () => _info(context, 'حذف الحساب', 'ابعت طلب الحذف لخدمة العملاء وهنحذف حسابك وبياناتك.')),
            _row('تسجيل الخروج', onTap: demo ? null : () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) Navigator.pop(context);
            }),
            _row('حول', v: buildTag, onTap: () => _info(context, 'altloo Eg', 'نسخة $buildTag\nتطبيق غرف صوتية.')),
          ]),
        ),
      ]),
    ));
  }
}


/// Chat icon for the Messages tab with a red count of unread direct messages.
class MsgTabIcon extends StatefulWidget {
  final bool selected;
  const MsgTabIcon({super.key, this.selected = false});
  @override
  State<MsgTabIcon> createState() => _MsgTabIconState();
}

class _MsgTabIconState extends State<MsgTabIcon> {
  int n = 0;
  Timer? t;
  @override
  void initState() {
    super.initState();
    _load();
    t = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (demo) {
      if (mounted) setState(() => n = 2);
      return;
    }
    try {
      final c = Supabase.instance.client;
      final me = c.auth.currentUser?.id;
      if (me == null) return;
      final r = await c.from('dms').select('id').eq('to_id', me).eq('read', false).limit(99);
      if (mounted) setState(() => n = r.length);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Stack(clipBehavior: Clip.none, children: [
      Icon(widget.selected ? Icons.chat_bubble : Icons.chat_bubble_outline, color: widget.selected ? Colors.black : null),
      if (n > 0 && !widget.selected)
        Positioned(
          top: -5, right: -7,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
            child: Text(n > 99 ? '99+' : '$n', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
    ]);
  }
}
