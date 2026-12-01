import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart' show demo, gold, bg, card;

const seatOptions = [8, 15, 20];
const roomCategories = ['دردشة', 'موسيقى', 'ألعاب', 'مناسبات', 'تعليم', 'ترفيه'];
const themeSwatches = <List<Color>>[
  [Color(0xFF7A5314), Color(0xFF2A1A0A)],
  [Color(0xFF0B5A8A), Color(0xFF06243A)],
  [Color(0xFF5B2BB5), Color(0xFF22103F)],
  [Color(0xFF8A1F0B), Color(0xFF2E0D06)],
  [Color(0xFF0B7A5A), Color(0xFF05281E)],
  [Color(0xFF8A3FD0), Color(0xFF2A1038)],
];

/// Full room settings: name, description, seats, theme, mode, category,
/// mic requests, admins and the ban list. Server-enforced.
class RoomSettingsScreen extends StatefulWidget {
  final String roomId;
  final Map? initial;
  const RoomSettingsScreen({super.key, required this.roomId, this.initial});
  @override
  State<RoomSettingsScreen> createState() => _RoomSettingsScreenState();
}

class _RoomSettingsScreenState extends State<RoomSettingsScreen> {
  final name = TextEditingController();
  final desc = TextEditingController();
  final adminId = TextEditingController();
  bool loading = true;
  String msg = '';
  int seats = 8;
  int theme = 0;
  String mode = 'open';
  String category = '';
  bool micRequest = true;
  bool isOwner = false;
  List admins = [];
  List bans = [];

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _apply(widget.initial!);
      loading = false;
    } else {
      _load();
    }
  }

  void _apply(Map s) {
    name.text = '${s['name'] ?? ''}';
    desc.text = '${s['description'] ?? ''}';
    seats = ((s['seats'] ?? 8) as num).toInt();
    theme = ((s['theme'] ?? 0) as num).toInt();
    mode = '${s['mode'] ?? 'open'}';
    category = '${s['category'] ?? ''}';
    micRequest = s['mic_request'] != false;
    isOwner = s['is_owner'] == true;
    admins = List.from(s['admins'] ?? []);
    bans = List.from(s['bans'] ?? []);
  }

  Future<void> _load() async {
    if (demo) {
      _apply({
        'name': 'غرفة الأصدقاء',
        'description': 'غرفة للكلام الحلو والهدايا',
        'seats': 15,
        'theme': 1,
        'mode': 'open',
        'category': 'موسيقى',
        'mic_request': true,
        'is_owner': true,
        'admins': [
          {'public_id': 10015, 'name': 'محمد'},
          {'public_id': 10021, 'name': 'سارة'},
        ],
        'bans': [
          {'public_id': 10033, 'name': 'أحمد', 'until': null},
        ],
      });
      setState(() => loading = false);
      return;
    }
    try {
      final r = await Supabase.instance.client.rpc('room_settings', params: {'p_room': widget.roomId}) as Map;
      _apply(Map.from(r));
      setState(() => loading = false);
    } catch (e) {
      setState(() {
        loading = false;
        msg = 'مقدرناش نحمل إعدادات الغرفة';
      });
    }
  }

  Future<void> _save() async {
    if (name.text.trim().length < 2) {
      setState(() => msg = 'اسم الغرفة قصير');
      return;
    }
    if (demo) {
      setState(() => msg = 'اتحفظت (ديمو)');
      return;
    }
    try {
      await Supabase.instance.client.rpc('save_room_settings', params: {
        'p_room': widget.roomId,
        'p_name': name.text.trim(),
        'p_desc': desc.text.trim(),
        'p_seats': seats,
        'p_theme': theme,
        'p_mode': mode,
        'p_category': category,
        'p_mic_request': micRequest,
      });
      setState(() => msg = 'اتحفظت الإعدادات ✅');
    } catch (e) {
      setState(() => msg = 'الحفظ فشل: ${'$e'.length > 70 ? '${'$e'}'.substring(0, 70) : e}');
    }
  }

  Future<void> _admin(String id, bool on) async {
    final pid = int.tryParse(id.trim());
    if (pid == null) {
      setState(() => msg = 'اكتب ID صح');
      return;
    }
    if (demo) {
      setState(() {
        if (on) {
          admins.add({'public_id': pid, 'name': 'مستخدم $pid'});
        } else {
          admins.removeWhere((x) => '${x['public_id']}' == '$pid');
        }
      });
      return;
    }
    try {
      await Supabase.instance.client.rpc('set_room_admin', params: {'p_room': widget.roomId, 'p_public_id': pid, 'p_on': on});
      adminId.clear();
      await _load();
    } catch (e) {
      setState(() => msg = 'مش عارف أحفظ المشرف');
    }
  }

  Future<void> _unban(String id) async {
    if (demo) {
      setState(() => bans.removeWhere((x) => '${x['public_id']}' == id));
      return;
    }
    try {
      await Supabase.instance.client.rpc('room_unban', params: {'p_room': widget.roomId, 'p_public_id': int.tryParse(id)});
      await _load();
    } catch (e) {
      setState(() => msg = 'مش عارف أفك الحظر');
    }
  }

  Widget _section(String t, List<Widget> kids) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withOpacity(.28))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t, style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 10),
          ...kids,
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          title: const Text('إعدادات الغرفة', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            TextButton.icon(onPressed: loading ? null : _save, icon: const Icon(Icons.check, color: gold), label: const Text('حفظ', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
          ],
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(14), children: [
                if (msg.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: gold))),
                _section('اسم الغرفة ووصفها', [
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الغرفة', border: OutlineInputBorder(), isDense: true)),
                  const SizedBox(height: 10),
                  TextField(controller: desc, maxLines: 2, maxLength: 200, decoration: const InputDecoration(labelText: 'وصف قصير', border: OutlineInputBorder(), isDense: true, counterText: '')),
                ]),
                _section('عدد المايكات', [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    for (final n in seatOptions)
                      ChoiceChip(
                        label: Text('$n مايك'),
                        selected: seats == n,
                        selectedColor: gold,
                        labelStyle: TextStyle(color: seats == n ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                        onSelected: (_) => setState(() => seats = n),
                      ),
                  ]),
                  const SizedBox(height: 6),
                  const Text('لو قللت العدد، المقاعد الزيادة بتتقفل وبتفضى لوحدها', style: TextStyle(color: Colors.white54, fontSize: 11)),
                ]),
                _section('سمة الغرفة', [
                  Wrap(spacing: 12, runSpacing: 10, children: [
                    for (var i = 0; i < themeSwatches.length; i++)
                      GestureDetector(
                        onTap: () => setState(() => theme = i),
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: themeSwatches[i]), border: Border.all(color: theme == i ? gold : Colors.white24, width: theme == i ? 3 : 1)),
                        ),
                      ),
                  ]),
                ]),
                _section('طريقة الكلام في الغرفة', [
                  Row(children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const SizedBox(width: double.infinity, child: Text('مفتوح للكل', textAlign: TextAlign.center)),
                        selected: mode == 'open',
                        selectedColor: gold,
                        labelStyle: TextStyle(color: mode == 'open' ? Colors.black : Colors.white),
                        onSelected: (_) => setState(() => mode = 'open'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: const SizedBox(width: double.infinity, child: Text('بالتعيين', textAlign: TextAlign.center)),
                        selected: mode == 'appointed',
                        selectedColor: gold,
                        labelStyle: TextStyle(color: mode == 'appointed' ? Colors.black : Colors.white),
                        onSelected: (_) => setState(() => mode = 'appointed'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text(mode == 'appointed' ? 'الغرفة بالتعيين: صاحب الغرفة والمشرفين بس هما اللي يقدروا يطلّعوا حد على المايك' : 'مفتوح للكل: أي حد يقدر يطلع على مايك فاضي', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: micRequest,
                    activeColor: gold,
                    onChanged: (v) => setState(() => micRequest = v),
                    title: const Text('طلب المايك مفتوح'),
                    subtitle: const Text('لو قفلته، محدش يقدر يطلع مايك غير صاحب الغرفة والمشرفين', style: TextStyle(fontSize: 11)),
                  ),
                ]),
                _section('تصنيف الغرفة', [
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in roomCategories)
                      ChoiceChip(
                        label: Text(c),
                        selected: category == c,
                        selectedColor: gold,
                        labelStyle: TextStyle(color: category == c ? Colors.black : Colors.white),
                        onSelected: (v) => setState(() => category = v ? c : ''),
                      ),
                  ]),
                ]),
                _section('مشرفين الغرفة', [
                  for (final a in admins)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.shield, color: gold),
                      title: Text('${a['name']}'),
                      subtitle: Text('ID ${a['public_id']}'),
                      trailing: IconButton(icon: const Icon(Icons.close, color: Colors.redAccent), onPressed: () => _admin('${a['public_id']}', false)),
                    ),
                  Row(children: [
                    Expanded(
                      child: TextField(controller: adminId, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'ID المستخدم', border: OutlineInputBorder(), isDense: true)),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: () => _admin(adminId.text, true), child: const Text('ضيف مشرف')),
                  ]),
                  const SizedBox(height: 4),
                  const Text('المشرفين يقفلوا المايكات ويسيبوا حد من غير ما يقدروا يطردوا صاحب الغرفة', style: TextStyle(color: Colors.white54, fontSize: 11)),
                ]),
                _section('المحظورين', [
                  if (bans.isEmpty) const Text('مفيش محظورين', style: TextStyle(color: Colors.white54)),
                  for (final b in bans)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.block, color: Colors.redAccent),
                      title: Text('${b['name']}'),
                      subtitle: Text('ID ${b['public_id']}'),
                      trailing: TextButton(onPressed: () => _unban('${b['public_id']}'), child: const Text('فك الحظر', style: TextStyle(color: gold))),
                    ),
                ]),
                const SizedBox(height: 40),
              ]),
      ),
    );
  }
}
