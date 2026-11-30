import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart' show demo;

/// Role badges the owner assigns by hand. Looked up by user id (uuid) or public id.
class Badges {
  static final Map<String, String> _m = {};
  static DateTime _at = DateTime.fromMillisecondsSinceEpoch(0);
  static const labels = {'admin': 'أدمن', 'super': 'سوبر أدمن', 'room_owner': 'مالك الغرفة', 'management': 'الإدارة', 'legend': 'أسطورة الشحن', 'agent': 'وكيل شحن', 'host_agent': 'وكيل مضيفين', 'host': 'مضيف'};
  static const colors = {
    'admin': [Color(0xFF1E6FD9), Color(0xFF6FB4FF)],
    'super': [Color(0xFF8A1F0B), Color(0xFFFF8A3D)],
    'room_owner': [Color(0xFF0B7A5A), Color(0xFF3DDBA6)],
    'management': [Color(0xFF5A3606), Color(0xFFFFD36B)],
    'legend': [Color(0xFFB3122B), Color(0xFFFFD36B)],
    'agent': [Color(0xFF0B5A8A), Color(0xFFFFD36B)],
    'host_agent': [Color(0xFF5B2BB5), Color(0xFFFFD36B)],
    'host': [Color(0xFF8A3FD0), Color(0xFFFFB3E6)],
  };

  static Future<void> load({bool force = false}) async {
    if (demo) {
      _m['10002'] = 'management';
      _m['10015'] = 'agent';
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
  final bool skipLegend;
  const RoleBadge(this.id, {super.key, this.size = 10, this.skipLegend = false});
  @override
  Widget build(BuildContext context) {
    final b = Badges.of(id);
    if (b == null || !Badges.labels.containsKey(b) || (skipLegend && const ['legend', 'agent', 'host_agent', 'host'].contains(b))) return const SizedBox.shrink();
    final c = Badges.colors[b]!;
    return Container(
      margin: const EdgeInsetsDirectional.only(start: 4),
      padding: EdgeInsets.symmetric(horizontal: size * .6, vertical: size * .15),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: c),
        borderRadius: BorderRadius.circular(size),
        border: Border.all(color: Colors.white70, width: .8),
      ),
      child: Text(b == 'legend' ? '👑 ${Badges.labels[b]!}' : b == 'agent' ? '💰 ${Badges.labels[b]!}' : b == 'host_agent' ? '🎙 ${Badges.labels[b]!}' : b == 'host' ? '🎤 ${Badges.labels[b]!}' : Badges.labels[b]!, style: TextStyle(color: const ['legend', 'agent', 'host_agent', 'host'].contains(b) ? Colors.white : Colors.black, fontSize: size, fontWeight: FontWeight.w900)),
    );
  }
}


/// Ornate "ID" chip: red shield with ID, the number, and the title tag (e.g. أسطورة الشحن) next to it.
class IdChip extends StatelessWidget {
  final int publicId;
  const IdChip(this.publicId, {super.key});
  @override
  Widget build(BuildContext context) {
    final legend = const ['legend', 'agent', 'host_agent', 'host'].contains(Badges.of(publicId));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsetsDirectional.fromSTEB(4, 3, 12, 3),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF7A4A08), Color(0xFFFFD36B), Color(0xFF7A4A08)]),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFFF0B0), width: 1.2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: const Color(0xFFB3122B), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFFFD36B), width: 1.2)),
            child: const Text('ID', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 6),
          Text('$publicId', style: const TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w900)),
        ]),
      ),
      if (legend) ...[
        const SizedBox(width: 6),
        RoleBadge(publicId, size: 12),
      ],
    ]);
  }
}
