import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart' show demo;

/// Role badges the owner assigns by hand. Looked up by user id (uuid) or public id.
class Badges {
  static final Map<String, String> _m = {};
  static DateTime _at = DateTime.fromMillisecondsSinceEpoch(0);
  static const labels = {'admin': 'أدمن', 'super': 'سوبر أدمن', 'room_owner': 'مالك الغرفة', 'management': 'الإدارة'};
  static const colors = {
    'admin': [Color(0xFF1E6FD9), Color(0xFF6FB4FF)],
    'super': [Color(0xFF8A1F0B), Color(0xFFFF8A3D)],
    'room_owner': [Color(0xFF0B7A5A), Color(0xFF3DDBA6)],
    'management': [Color(0xFF5A3606), Color(0xFFFFD36B)],
  };

  static Future<void> load({bool force = false}) async {
    if (demo) {
      _m['10002'] = 'management';
      _m['10015'] = 'super';
      _m['10021'] = 'admin';
      return;
    }
    if (!force && DateTime.now().difference(_at).inMinutes < 5) return;
    try {
      final r = await Supabase.instance.client.rpc('get_badges') as List;
      _m.clear();
      for (final x in r) {
        _m['${x['user_id']}'] = '${x['badge']}';
        _m['${x['public_id']}'] = '${x['badge']}';
      }
      _at = DateTime.now();
    } catch (_) {}
  }

  static String? of(Object? id) => _m['$id'];
}

class RoleBadge extends StatelessWidget {
  final Object? id;
  final double size;
  const RoleBadge(this.id, {super.key, this.size = 10});
  @override
  Widget build(BuildContext context) {
    final b = Badges.of(id);
    if (b == null || !Badges.labels.containsKey(b)) return const SizedBox.shrink();
    final c = Badges.colors[b]!;
    return Container(
      margin: const EdgeInsetsDirectional.only(start: 4),
      padding: EdgeInsets.symmetric(horizontal: size * .6, vertical: size * .15),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: c),
        borderRadius: BorderRadius.circular(size),
        border: Border.all(color: Colors.white70, width: .8),
      ),
      child: Text(Badges.labels[b]!, style: TextStyle(color: Colors.black, fontSize: size, fontWeight: FontWeight.w900)),
    );
  }
}
