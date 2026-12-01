import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart' show demo, gold, bg, card;

/// Badges the owner assigns by hand, several per user, shown as chips on the
/// profile page. Codes are stable; [label] turns them into what people see.
class UserBadges {
  static final Map<String, List<String>> _m = {};
  static DateTime _at = DateTime.fromMillisecondsSinceEpoch(0);

  static const presets = <String, String>{
    'super_admin': 'سوبر أدمن',
    'week_first': 'الأول أسبوعياً',
    'rising_star': 'النجم الصاعد',
    'best_duo': 'أفضل ثنائي',
  };

  static const _colors = <String, List<Color>>{
    'super_admin': [Color(0xFF8A1F0B), Color(0xFFFF8A3D)],
    'week_first': [Color(0xFF6B4A0F), Color(0xFFFFD36B)],
    'rising_star': [Color(0xFF0B5A8A), Color(0xFF7FE3FF)],
    'best_duo': [Color(0xFF4B1E8A), Color(0xFFFFB3E6)],
  };

  static String label(String code) => presets[code] ?? code;

  static Future<void> load({bool force = false}) async {
    if (demo) {
      _m['10002'] = ['super_admin', 'week_first'];
      _m['10015'] = ['rising_star', 'best_duo'];
      return;
    }
    if (!force && DateTime.now().difference(_at).inMinutes < 3) return;
    try {
      final r = await Supabase.instance.client.rpc('get_user_badges') as List;
      _m.clear();
      for (final x in r) {
        final c = '${x['badge']}';
        for (final k in ['${x['user_id']}', '${x['public_id']}']) {
          (_m[k] ??= <String>[]).add(c);
        }
      }
      _at = DateTime.now();
    } catch (_) {}
  }

  static List<String> of(Object? id) => _m['$id'] ?? const [];
}

/// The chips themselves: gold-brown family, one gradient per preset.
class BadgeChips extends StatelessWidget {
  final Object? id;
  final double size;
  const BadgeChips(this.id, {super.key, this.size = 11});
  @override
  Widget build(BuildContext context) {
    final list = UserBadges.of(id);
    if (list.isEmpty) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final b in list)
          Container(
            padding: EdgeInsets.symmetric(horizontal: size * .85, vertical: size * .34),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: UserBadges._colors[b] ?? const [Color(0xFF6B4A0F), Color(0xFFFFD36B)]),
              borderRadius: BorderRadius.circular(size),
              border: Border.all(color: const Color(0xFFFFE9A8).withOpacity(.75), width: .8),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(.35), blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: Text(UserBadges.label(b), style: TextStyle(color: const Color(0xFF1A1200), fontSize: size, fontWeight: FontWeight.w900)),
          ),
      ],
    );
  }
}

/// Owner-only: turn badges on and off for one user, plus a free-text badge.
class BadgeAdminBody extends StatefulWidget {
  final int publicId;
  final String name;
  const BadgeAdminBody({super.key, required this.publicId, required this.name});
  @override
  State<BadgeAdminBody> createState() => _BadgeAdminBodyState();
}

class _BadgeAdminBodyState extends State<BadgeAdminBody> {
  final Set<String> on = {};
  final c = TextEditingController();
  bool loading = true;
  String msg = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (demo) {
      setState(() {
        on
          ..clear()
          ..addAll(['super_admin']);
        loading = false;
      });
      return;
    }
    try {
      final r = await Supabase.instance.client.rpc('admin_user_badges', params: {'p_public_id': widget.publicId}) as List;
      setState(() {
        on
          ..clear()
          ..addAll([for (final x in r) '$x']);
        loading = false;
      });
    } catch (_) {
      setState(() {
        loading = false;
        msg = 'مقدرناش نحمل البادجات';
      });
    }
  }

  Future<void> _toggle(String b, bool v) async {
    setState(() => v ? on.add(b) : on.remove(b));
    if (demo) return;
    try {
      await Supabase.instance.client.rpc('admin_toggle_user_badge', params: {'p_public_id': widget.publicId, 'p_badge': b, 'p_on': v});
      await UserBadges.load(force: true);
    } catch (_) {
      setState(() => msg = 'الحفظ فشل، جرب تاني');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(color: card, borderRadius: const BorderRadius.vertical(top: Radius.circular(22)), border: Border(top: BorderSide(color: gold.withOpacity(.6)))),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: loading
            ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
            : SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('بادجات ${widget.name} • ID ${widget.publicId}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text('بتظهر في الصفحة الشخصية على طول من غير تحديث', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 12),
                  for (final e in UserBadges.presets.entries)
                    SwitchListTile(
                      value: on.contains(e.key),
                      onChanged: (v) => _toggle(e.key, v),
                      activeColor: gold,
                      title: Row(children: [Text(UserBadges.label(e.key), style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(width: 8), badgeChipPreview(e.key)]),
                    ),
                  if (on.any((b) => !UserBadges.presets.containsKey(b)))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final b in on.where((b) => !UserBadges.presets.containsKey(b)))
                          InputChip(label: Text(b), onDeleted: () => _toggle(b, false), deleteIcon: const Icon(Icons.close, size: 16), backgroundColor: const Color(0xFFFFD36B), labelStyle: const TextStyle(color: Color(0xFF1A1200), fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: c,
                        style: const TextStyle(fontSize: 14),
                        decoration: const InputDecoration(hintText: 'بادج بكلامك (مثلاً: بطل الأسبوع)', border: OutlineInputBorder(), isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                      onPressed: () async {
                        final t = c.text.trim();
                        if (t.isEmpty) return;
                        c.clear();
                        await _toggle(t, true);
                      },
                      child: const Text('إضافة'),
                    ),
                  ]),
                  if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
                ]),
              ),
      ),
    );
  }
}

Widget badgeChipPreview(String code) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(gradient: LinearGradient(colors: UserBadges._colors[code] ?? const [Color(0xFF6B4A0F), Color(0xFFFFD36B)]), borderRadius: BorderRadius.circular(10)),
        child: Text(UserBadges.label(code), style: const TextStyle(color: Color(0xFF1A1200), fontSize: 10, fontWeight: FontWeight.w900)),
      );

/// Web-demo page: the profile chips and the owner sheet in one shot.
class BadgeDemoPage extends StatelessWidget {
  const BadgeDemoPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(.4))),
                child: Column(children: const [
                  CircleAvatar(radius: 40, backgroundColor: Color(0xFFFFD36B), child: Icon(Icons.person, size: 44, color: Colors.black)),
                  SizedBox(height: 10),
                  Text('محمد', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  BadgeChips(10002, size: 12),
                  SizedBox(height: 12),
                  Text('النجم الساطع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  BadgeChips(10015, size: 12),
                ]),
              ),
              const SizedBox(height: 16),
              const BadgeAdminBody(publicId: 10002, name: 'محمد'),
            ]),
          ),
        ),
      ),
    );
  }
}
