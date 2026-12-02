import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main.dart' show demo, gold, HomeScreen;

/// First-run screen after sign-in: avatar, nickname, gender and birth date.
/// Adults only (18+).
class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key, this.onDone});
  final VoidCallback? onDone;

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _name = TextEditingController();
  String? gender;
  DateTime? birth;
  bool agreed = false;
  bool busy = false;
  String? avatar;
  String msg = '';

  @override
  void initState() {
    super.initState();
    if (!demo) _load();
  }

  Future<void> _load() async {
    try {
      final c = Supabase.instance.client;
      final p = await c.from('profiles').select('display_name,gender,birth_date,avatar_url').eq('id', c.auth.currentUser!.id).single();
      if (!mounted) return;
      setState(() {
        _name.text = (p['display_name'] ?? '') as String;
        gender = p['gender'] as String?;
        birth = p['birth_date'] == null ? null : DateTime.tryParse('${p['birth_date']}');
        avatar = p['avatar_url'] as String?;
      });
    } catch (_) {}
  }

  Future<void> _pickAvatar() async {
    if (demo) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return;
    try {
      final bytes = await x.readAsBytes();
      if (bytes.length > 6 * 1024 * 1024) {
        setState(() => msg = 'الصورة كبيرة (أكتر من 6 ميجا)');
        return;
      }
      final c = Supabase.instance.client;
      final path = '${c.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await c.storage.from('avatars').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
      final url = c.storage.from('avatars').getPublicUrl(path);
      await c.from('profiles').update({'avatar_url': url}).eq('id', c.auth.currentUser!.id);
      if (mounted) setState(() => avatar = url);
    } catch (_) {
      if (mounted) setState(() => msg = 'مقدرناش نرفع الصورة');
    }
  }

  bool get _adult {
    final b = birth;
    if (b == null) return false;
    final now = DateTime.now();
    var age = now.year - b.year;
    if (now.month < b.month || (now.month == b.month && now.day < b.day)) age--;
    return age >= 18;
  }

  bool get _ready => _name.text.trim().isNotEmpty && gender != null && birth != null && _adult && agreed && !busy;

  Future<void> _submit() async {
    if (!_ready) return;
    setState(() {
      busy = true;
      msg = '';
    });
    if (demo) {
      if (widget.onDone != null) {
        widget.onDone!();
      } else {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
      return;
    }
    try {
      final c = Supabase.instance.client;
      await c.rpc('update_my_profile', params: {
        'p_name': _name.text.trim(),
        'p_gender': gender,
        'p_birth': birth!.toIso8601String().substring(0, 10),
      });
      if (!mounted) return;
      if (widget.onDone != null) {
        widget.onDone!();
      } else {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    } catch (e) {
      setState(() => msg = 'مقدرناش نحفظ البيانات. جرب تاني.');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2E1D0B), Color(0xFF1A1109), Color(0xFF0E0905)],
            ),
          ),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: gold.withOpacity(.7)),
                    ),
                    child: const Text('18+', style: TextStyle(color: Color(0xFFFFD36B), fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                  const Spacer(),
                  const Text('إكمال بيانات الحساب', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  if (Navigator.of(context).canPop())
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold.withOpacity(.6))),
                        child: const Icon(Icons.arrow_forward, color: gold, size: 20),
                      ),
                    ),
                ]),
                const SizedBox(height: 26),
                Center(
                  child: Stack(clipBehavior: Clip.none, children: [
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: Container(
                        width: 132, height: 132,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFFFD36B), width: 2.5),
                          boxShadow: [BoxShadow(color: gold.withOpacity(.45), blurRadius: 30)],
                          image: avatar != null && avatar!.isNotEmpty ? DecorationImage(image: NetworkImage(avatar!), fit: BoxFit.cover) : null,
                          color: const Color(0xFF241708),
                        ),
                        child: avatar != null && avatar!.isNotEmpty
                            ? null
                            : const Icon(Icons.person, size: 64, color: Color(0xFFFFD36B)),
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      left: 2,
                      child: GestureDetector(
                        onTap: _pickAvatar,
                        child: Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFE8B84A),
                            border: Border.all(color: const Color(0xFF160E06), width: 3),
                          ),
                          child: const Icon(Icons.photo_camera, size: 19, color: Colors.black),
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 26),
                const Align(alignment: Alignment.centerRight, child: Text('الاسم المستعار', style: TextStyle(color: Colors.white70, fontSize: 14))),
                const SizedBox(height: 8),
                TextField(
                  controller: _name,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(
                    hintText: 'اكتب اسمك',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: const Color(0xFF241708),
                    suffixIcon: const Icon(Icons.edit, color: gold, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: gold.withOpacity(.6))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: gold.withOpacity(.45))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFFFD36B), width: 1.6)),
                  ),
                ),
                const SizedBox(height: 22),
                const Align(alignment: Alignment.centerRight, child: Text('النوع', style: TextStyle(color: Colors.white70, fontSize: 14))),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _genderCard('female', 'أنثى', const Color(0xFFF48FB1), Icons.female)),
                  const SizedBox(width: 12),
                  Expanded(child: _genderCard('male', 'ذكر', const Color(0xFF64B5F6), Icons.male)),
                ]),
                const SizedBox(height: 22),
                const Align(alignment: Alignment.centerRight, child: Text('تاريخ الميلاد', style: TextStyle(color: Colors.white70, fontSize: 14))),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: const Color(0xFF241708),
                      border: Border.all(color: gold.withOpacity(.45)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.calendar_month, color: gold, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        birth == null ? 'اختار تاريخ ميلادك' : birth!.toIso8601String().substring(0, 10),
                        style: TextStyle(color: birth == null ? Colors.white38 : Colors.white, fontSize: 15),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 24),
                const Center(
                  child: Text('التطبيق للبالغين 18 عامًا فأكثر فقط',
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Checkbox(
                    value: agreed,
                    onChanged: (v) => setState(() => agreed = v == true),
                    activeColor: const Color(0xFFE8B84A),
                    checkColor: Colors.black,
                    side: BorderSide(color: gold.withOpacity(.8), width: 1.6),
                  ),
                  const Expanded(
                    child: Text('أقر بأن عمري 18 عامًا فأكثر وأن تاريخ ميلادي صحيح',
                        style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
                  ),
                ]),
                if (msg.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(msg, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _ready ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE8B84A),
                      disabledBackgroundColor: const Color(0xFF3A2A14),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    child: busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : const Text('متابعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _genderCard(String value, String label, Color color, IconData icon) {
    final sel = gender == value;
    return InkWell(
      onTap: () => setState(() => gender = value),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: sel ? const Color(0xFF2E1F0C) : const Color(0xFF1D1509),
          border: Border.all(color: sel ? const Color(0xFFFFD36B) : Colors.white12, width: sel ? 2 : 1),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 34),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final last = DateTime(now.year - 18, now.month, now.day);
    final d = await showDatePicker(
      context: context,
      initialDate: birth ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: last,
      helpText: 'تاريخ الميلاد',
    );
    if (d != null) setState(() => birth = d);
  }
}
