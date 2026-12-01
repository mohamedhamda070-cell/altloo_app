import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'badges.dart';
import 'userbadges.dart';
import 'main.dart' show demo, gold;

String _f(num n) => n.toInt().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

class UsersAdminScreen extends StatefulWidget {
  const UsersAdminScreen({super.key});
  @override
  State<UsersAdminScreen> createState() => _UsersAdminScreenState();
}

class _UsersAdminScreenState extends State<UsersAdminScreen> {
  List<Map> users = [];
  Map<String, int> bal = {};
  String q = '';
  String msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() => users = [
            {'id': 'a', 'public_id': 10002, 'display_name': 'محمد', 'role': 'owner', 'banned': false},
            {'id': 'b', 'public_id': 10003, 'display_name': 'أحمد', 'role': 'user', 'banned': false},
            {'id': 'c', 'public_id': 10004, 'display_name': 'سارة', 'role': 'user', 'banned': true},
          ]);
      return;
    }
    try {
      final c = Supabase.instance.client;
      final me = await c.from('profiles').select('role').eq('id', c.auth.currentUser!.id).single();
      iAmOwner = me['role'] == 'owner';
      final u = await c.from('profiles').select('id,public_id,display_name,role,banned').order('public_id');
      final w = await c.from('wallets').select('user_id,balance');
      setState(() {
        users = [for (final x in u) Map.from(x)];
        bal = {for (final x in w) x['user_id'] as String: (x['balance'] as num).toInt()};
      });
    } catch (_) {
      setState(() => msg = 'مقدرناش نحمل المستخدمين');
    }
  }

  void _badgeChoice(Map u) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(padding: const EdgeInsets.all(14), child: Text('شارة ${u['display_name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            for (final k in Badges.labels.keys)
              ListTile(
                leading: const Icon(Icons.military_tech, color: gold),
                title: Row(children: [Text(Badges.labels[k]!), RoleBadge(null, size: 1)]),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (demo) return;
                  await _rpc('admin_set_badge', {'p_public_id': u['public_id'], 'p_badge': k});
                  Badges.load(force: true);
                },
              ),
            ListTile(
              leading: const Icon(Icons.close, color: Colors.redAccent),
              title: const Text('شيل الشارة'),
              onTap: () async {
                Navigator.pop(ctx);
                if (demo) return;
                await _rpc('admin_set_badge', {'p_public_id': u['public_id'], 'p_badge': null});
                Badges.load(force: true);
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _agentPhone(Map u) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('رقم واتساب ${u['display_name']}'),
          content: TextField(controller: c, keyboardType: TextInputType.phone, textDirection: TextDirection.ltr, decoration: const InputDecoration(hintText: '+20...')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                if (demo) return;
                await _rpc('admin_set_agent_phone', {'p_public_id': u['public_id'], 'p_phone': c.text.trim()});
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _banChoice(Map u) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Padding(padding: EdgeInsets.all(14), child: Text('مدة الحظر من التطبيق كله', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            for (final o in const [['يوم واحد', 24], ['أسبوع', 168], ['شهر', 720], ['دائم', 0]])
              ListTile(
                leading: const Icon(Icons.block, color: gold),
                title: Text('${o[0]}'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (demo) return;
                  if (o[1] == 0) {
                    _rpc('admin_update_profile', {'p_public_id': u['public_id'], 'p_banned': true});
                  } else {
                    _rpc('ban_user_for', {'p_public_id': u['public_id'], 'p_hours': o[1]});
                  }
                },
              ),
          ]),
        ),
      ),
    );
  }

  Future<void> _rpc(String fn, Map<String, dynamic> p) async {
    try {
      await Supabase.instance.client.rpc(fn, params: p);
      msg = 'تم ✅';
    } catch (e) {
      msg = 'حصل خطأ: ${e.toString().length > 80 ? e.toString().substring(0, 80) : e}';
    }
    await _load();
    if (mounted) setState(() {});
  }

  bool iAmOwner = false;

  Future<void> _diamonds(Map u) async {
    final ctl = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('ألماس ${u['display_name']}'),
        content: TextField(
          controller: ctl,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: const InputDecoration(hintText: 'مثال: 5000 أو -200'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context, ctl.text.trim()), child: const Text('تنفيذ'))],
      ),
    );
    final n = int.tryParse(v ?? '');
    if (n == null || n == 0 || demo) return;
    await _rpc('admin_adjust_diamonds', {'p_public_id': u['public_id'], 'p_delta': n});
  }

  Future<void> _coins(Map u) async {
    final ctl = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('كوينز ${u['display_name']}'),
        content: TextField(
          controller: ctl,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          decoration: const InputDecoration(hintText: 'مثال: 500 أو -200'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context, ctl.text.trim()), child: const Text('تنفيذ'))],
      ),
    );
    final n = int.tryParse(v ?? '');
    if (n == null || n == 0 || demo) return;
    await _rpc('admin_adjust_coins', {'p_public_id': u['public_id'], 'p_delta': n, 'p_note': 'من لوحة التحكم'});
  }

  Future<void> _newId(Map u) async {
    final ctl = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('ID مميز لـ ${u['display_name']}'),
        content: TextField(
          controller: ctl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'مثال: 8888'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context, ctl.text.trim()), child: const Text('تغيير'))],
      ),
    );
    final n = int.tryParse(v ?? '');
    if (n == null || demo) return;
    await _rpc('admin_set_public_id', {'p_public_id': u['public_id'], 'p_new': n});
  }

  Future<void> _pro(Map u) async {
    final lv = await showDialog<int>(
      context: context,
      builder: (_) => SimpleDialog(
        title: Text('مستوى Pro لـ ${u['display_name']}'),
        children: [
          for (final e in const {0: 'إلغاء Pro (0)', 1: 'فضي (1)', 3: 'ذهبي (3)', 5: 'بلاتيني (5)', 7: 'ماسي (7)'}.entries)
            SimpleDialogOption(onPressed: () => Navigator.pop(context, e.key), child: Text(e.value, style: const TextStyle(fontSize: 17))),
        ],
      ),
    );
    if (lv == null || demo) return;
    await _rpc('admin_update_profile', {'p_public_id': u['public_id'], 'p_vip': lv});
  }

  void _open(Map u) {
    final owner = u['role'] == 'owner';
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1109),
      useRootNavigator: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text('${u['display_name']}  (ID ${u['public_id']})', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))),
            ListTile(
              leading: const Icon(Icons.monetization_on, color: gold),
              title: const Text('زوّد / انقص كوينز'),
              onTap: () {
                Navigator.pop(ctx);
                _coins(u);
              },
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium, color: gold),
              title: const Text('تفعيل Pro / VIP'),
              onTap: () {
                Navigator.pop(ctx);
                _pro(u);
              },
            ),
            if (!owner)
              ListTile(
                leading: const Icon(Icons.tag, color: gold),
                title: const Text('ID مميز'),
                onTap: () {
                  Navigator.pop(ctx);
                  _newId(u);
                },
              ),
            ListTile(
              leading: const Icon(Icons.military_tech, color: gold),
              title: const Text('شارة (الدور)'),
              onTap: () {
                Navigator.pop(ctx);
                _badgeChoice(u);
              },
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium, color: gold),
              title: const Text('بادجات الصفحة الشخصية (تعدد)'),
              subtitle: const Text('سوبر أدمن • الأول أسبوعياً • النجم الصاعد • أفضل ثنائي'),
              onTap: () {
                Navigator.pop(ctx);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => SafeArea(child: BadgeAdminBody(publicId: (u['public_id'] as num).toInt(), name: '${u['display_name']}')),
                );
              },
            ),
            if (iAmOwner)
              ListTile(
                leading: const Icon(Icons.diamond, color: gold),
                title: const Text('إضافة ألماس (للمالك فقط)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _diamonds(u);
                },
              ),
            ListTile(
              leading: const Icon(Icons.phone, color: gold),
              title: const Text('رقم وكيل الشحن'),
              onTap: () {
                Navigator.pop(ctx);
                _agentPhone(u);
              },
            ),
            if (!owner)
              ListTile(
                leading: Icon(u['banned'] == true ? Icons.lock_open : Icons.block, color: gold),
                title: Text(u['banned'] == true ? 'فك الحظر' : 'حظر'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (u['banned'] == true) {
                    if (!demo) _rpc('admin_update_profile', {'p_public_id': u['public_id'], 'p_banned': false});
                  } else {
                    _banChoice(u);
                  }
                },
              ),
            if (!owner)
              ListTile(
                leading: const Icon(Icons.admin_panel_settings, color: gold),
                title: Text(u['role'] == 'admin' ? 'شيل صلاحية الأدمن' : 'خليه أدمن'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (!demo) _rpc('admin_update_profile', {'p_public_id': u['public_id'], 'p_role': u['role'] == 'admin' ? 'user' : 'admin'});
                },
              ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = users.where((u) => q.isEmpty || '${u['display_name']} ${u['public_id']}'.contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة المستخدمين'), actions: [IconButton(icon: const Icon(Icons.how_to_reg, color: gold), tooltip: 'الداخلين للتطبيق', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecentUsersScreen())))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          onChanged: (v) => setState(() => q = v.trim()),
          decoration: InputDecoration(hintText: 'دور بالاسم أو الـID', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
        ),
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
        const SizedBox(height: 10),
        for (final u in list)
          Card(
            child: ListTile(
              onTap: () => _open(u),
              leading: CircleAvatar(backgroundColor: u['banned'] == true ? Colors.red : gold, child: Icon(u['banned'] == true ? Icons.block : Icons.person, color: Colors.black)),
              title: Text('${u['display_name']}'),
              subtitle: Text('ID ${u['public_id']} • ${u['role']}${u['banned'] == true ? ' • محظور' : ''}'),
              trailing: Text(_f(bal[u['id']] ?? 0), style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
            ),
          ),
      ]),
    );
  }
}

class RoomsAdminScreen extends StatefulWidget {
  const RoomsAdminScreen({super.key});
  @override
  State<RoomsAdminScreen> createState() => _RoomsAdminScreenState();
}

class _RoomsAdminScreenState extends State<RoomsAdminScreen> {
  List<Map> rooms = [];
  String msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() => rooms = [
            {'id': '1', 'name': 'سهرة الشلة', 'seats': 8, 'active': true},
            {'id': '2', 'name': 'كورة وقهوة', 'seats': 8, 'active': false},
          ]);
      return;
    }
    try {
      final r = await Supabase.instance.client.from('rooms').select('id,name,seats,active').order('created_at', ascending: false);
      setState(() => rooms = [for (final x in r) Map.from(x)]);
    } catch (_) {
      setState(() => msg = 'مقدرناش نحمل الغرف');
    }
  }

  Future<void> _toggle(Map r) async {
    if (demo) return;
    try {
      await Supabase.instance.client.from('rooms').update({'active': r['active'] != true}).eq('id', r['id']);
      msg = r['active'] == true ? 'اتقفلت' : 'اتفتحت';
    } catch (_) {
      msg = 'حصل خطأ';
    }
    await _load();
    if (mounted) setState(() {});
  }

  Future<void> _rename(Map r) async {
    final ctl = TextEditingController(text: '${r['name']}');
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('اسم الغرفة'),
        content: TextField(controller: ctl),
        actions: [TextButton(onPressed: () => Navigator.pop(context, ctl.text.trim()), child: const Text('حفظ'))],
      ),
    );
    if (v == null || v.isEmpty || demo) return;
    try {
      await Supabase.instance.client.from('rooms').update({'name': v}).eq('id', r['id']);
    } catch (_) {}
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة الغرف')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
        for (final r in rooms)
          Card(
            child: ListTile(
              onTap: () => _rename(r),
              leading: Icon(r['active'] == true ? Icons.graphic_eq : Icons.lock, color: gold),
              title: Text('${r['name']}'),
              subtitle: Text('${r['seats']} مقاعد • ${r['active'] == true ? 'مفتوحة' : 'مقفولة'}'),
              trailing: TextButton(onPressed: () => _toggle(r), child: Text(r['active'] == true ? 'اقفل' : 'افتح')),
            ),
          ),
      ]),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(padding: const EdgeInsets.all(20), children: const [
        Center(child: Icon(Icons.mic_external_on, color: gold, size: 70)),
        SizedBox(height: 12),
        Center(child: Text('altloo Eg', style: TextStyle(color: gold, fontSize: 28, fontWeight: FontWeight.bold))),
        SizedBox(height: 18),
        Text('تطبيق غرف صوتية عربي: تكلم مع أصحابك، ابعت هدايا، وخصص مدخلك من المتجر.', style: TextStyle(fontSize: 16, height: 1.6)),
        SizedBox(height: 14),
        Text('الدعم: من خدمة العملاء داخل التطبيق', style: TextStyle(color: gold, fontSize: 16)),
        SizedBox(height: 14),
        Text('الألعاب في التطبيق ألعاب مهارة فقط ومجانية.', style: TextStyle(color: Colors.white70)),
      ]),
    );
  }
}


/// Who joined the app lately (Google sign-up is open, so the owner just watches this list).
class RecentUsersScreen extends StatefulWidget {
  const RecentUsersScreen({super.key});
  @override
  State<RecentUsersScreen> createState() => _RecentUsersScreenState();
}

class _RecentUsersScreenState extends State<RecentUsersScreen> {
  List<Map> rows = [];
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
        rows = [
          {'public_id': 50000061, 'display_name': 'سارة', 'email': 'sara@example.com', 'joined': '2026-11-30T15:10:00Z', 'last_seen': '2026-11-30T16:02:00Z', 'banned': false},
          {'public_id': 50000060, 'display_name': 'أحمد', 'email': 'ahmed@example.com', 'joined': '2026-11-29T12:00:00Z', 'last_seen': '2026-11-30T09:30:00Z', 'banned': false},
        ];
      });
      return;
    }
    try {
      final r = await Supabase.instance.client.rpc('admin_recent_users', params: {'p_limit': 200}) as List;
      rows = [for (final x in r) Map.from(x)];
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  String _d(dynamic v) {
    final t = DateTime.tryParse('$v')?.toLocal();
    if (t == null) return '-';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text('الداخلين للتطبيق (${rows.length})')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(children: [
                for (final r in rows)
                  ListTile(
                    leading: const Icon(Icons.person, color: gold),
                    title: Text('${r['display_name']}  •  ID ${r['public_id']}'),
                    subtitle: Text('${r['email']}\nدخل: ${_d(r['joined'])}   آخر دخول: ${_d(r['last_seen'])}'),
                    isThreeLine: true,
                    trailing: r['banned'] == true ? const Icon(Icons.block, color: Colors.redAccent) : null,
                  ),
              ]),
      ),
    );
  }
}
